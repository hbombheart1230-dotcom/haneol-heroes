class_name BotVineTrace
extends RefCounted
## 손 봇 10판 (12-23): 묵포공의 필살 답 '덩굴 긋기' (빌드 25, PilsalVineAnswer)를 사람 손으로 푼다.
## 게임이 받는 것: 걸은 걸음만 긋는다 (내닫기는 안 그어짐) · 어느 끝에서든 · 끊었다 이어도 됨 · 걸음 곁 마디가 참 · 거의 다 차면 풀림.
## 봇이 쓰는 것은 화면에 보이는 것뿐: 흐린 밑그림(마디 자리)과 먹이 찬 마디. 얼마나 차야 풀리는지·마디가 차는 너비는 읽지 않는다.
## 사람 한계: 창을 알아보는 시간은 BotAnswer.delay (그 손의 react 최대 + 읽는 시간). 가까운 끝으로 걸어가 차례로 긋는다.
##  방향은 STEER초마다 고쳐 잡고 그때마다 그 손의 aim_err만큼 틀린다 (그 사이에는 그대로 감 → 굽이에서 선을 벗어날 수 있다).
##  걷는 빠르기는 창마다 SLOW~1배 [짐작]. 예고를 피하는 동안은 BotDecision이 이 손을 부르지 않는다 = 선을 떠남, 돌아와서 잇는다.
##  지나친 빈 마디는 끝까지 간 뒤 돌아가 메운다 (빈 데가 보이니까). 긋는 동안 내닫지 않는다.
## 못 풀고 창이 끝나면 굳은 범위에서 BotPilsalOut이 내달아 나간다. 클래스가 없는 빌드(24 이하)에서도 읽히게 이름 대신 표시(meta)로 읽는다.

const META := &"pilsal_vine"
const STEER := 0.25  ## 방향을 고쳐 잡는 사이 (초) [짐작: 눈으로 보고 손가락을 고치는 한 번 — 그 손 react의 아래쪽]
const SLOW := 0.85  ## 가장 느린 창의 빠르기 [짐작]
const LOOK := 2  ## 이만큼 앞 마디를 보고 걷는다 [짐작: 발밑이 아니라 조금 앞]
const ACORN_PAD := 15.0  ## 도토리 예고 테에서 이만큼 더 나간다 [짐작: 몸 반지름]
const OFF := 50.0  ## 가장 가까운 마디가 이보다 멀면 '선 밖'으로 센다 (셈만)

static var _win := -1
static var _dir := 0
static var _ptr := -1
static var _aim := Vector2.ZERO
static var _aim_at := -INF
static var _aims := 0
static var _k := 1.0
static var _back := false
static var c := {}


static func reset() -> void:
	c = {"n": 0, "walk_s": 0.0, "off_s": 0.0, "skipped": 0, "back": 0}
	_win = -1
	_dir = 0


## 순수: 어느 끝에서 시작하나 (+1 = 첫 마디부터, -1 = 끝 마디부터).
static func start_dir(pos: Vector2, cells: PackedVector2Array) -> int:
	return 1 if pos.distance_squared_to(cells[0]) <= pos.distance_squared_to(cells[cells.size() - 1]) else -1


## 순수: ptr 마디를 지나쳤나 — 아직 안 찼는데 다음 마디가 더 가깝다.
static func passed(pos: Vector2, cells: PackedVector2Array, ptr: int, dir: int) -> bool:
	var nx := ptr + dir
	return nx >= 0 and nx < cells.size() and pos.distance_squared_to(cells[nx]) < pos.distance_squared_to(cells[ptr])


## 순수: 안 찬 마디 가운데 가장 가까운 것 (없으면 -1).
static func nearest_open(pos: Vector2, cells: PackedVector2Array, inked: Array) -> int:
	var best := -1
	var bd := INF
	for i in cells.size():
		var d := pos.distance_squared_to(cells[i])
		if not bool(inked[i]) and d < bd:
			bd = d
			best = i
	return best


## 순수: 고쳐 잡은 방향 (roll 0~1 → ±err_deg).
static func steer(to: Vector2, roll: float, err_deg: float) -> Vector2:
	return to.normalized().rotated(deg_to_rad((roll * 2.0 - 1.0) * err_deg)) if to.length_squared() > 1.0 else Vector2.ZERO


## 매 틱 (BotAnswerMove, 아는 손이 움직여도 될 때만): 덩굴을 긋는 중이면 true.
static func tick(boss: Enemy, p: Player, now: float) -> bool:
	var v: Object = boss.get_meta(META) as Object if boss.has_meta(META) else null
	if v == null or float(v.get(&"bind_at")) < INF:
		return false
	var cells: PackedVector2Array = v.get(&"cells")
	var inked: Array = Array(v.get(&"inked"))
	if cells.is_empty() or inked.size() != cells.size():
		return false
	if c.is_empty():
		reset()
	var pos := p.global_position
	if _win != BotAnswer.windows or _dir == 0:
		begin(pos, cells, BotAnswer.windows)
	var goal := goal_of(pos, cells, inked)
	if goal == Vector2.INF:
		return false
	if now >= _aim_at:
		_aim_at = now + STEER
		_aims += 1
		_aim = steer(goal - pos, BotRng.f(&"vine_aim", [_win, _aims]), BotAnswerMove._aim_err())
	p.set_move_input(_aim * _k)
	c["walk_s"] += BotDecision.DT
	c["off_s"] += BotDecision.DT if inked.has(true) and off_line(pos, cells) else 0.0
	return true


## 새 창: 가까운 끝에서 시작.
static func begin(pos: Vector2, cells: PackedVector2Array, win: int) -> void:
	if c.is_empty():
		reset()
	_win = win
	_dir = start_dir(pos, cells)
	_ptr = 0 if _dir > 0 else cells.size() - 1
	_k = BotRng.range_f(&"vine_k", [_win], SLOW, 1.0)
	_aim_at = -INF
	_aims = 0
	_back = false
	c["n"] += 1


## 지금 걸어갈 곳 (begin 뒤): 차례의 다음 마디 조금 앞, 끝까지 갔으면 가장 가까운 빈 마디. 다 찼으면 INF.
static func goal_of(pos: Vector2, cells: PackedVector2Array, inked: Array) -> Vector2:
	var began := inked.has(true)
	while _ptr >= 0 and _ptr < cells.size() and (bool(inked[_ptr]) or (began and passed(pos, cells, _ptr, _dir))):
		c["skipped"] += 0 if bool(inked[_ptr]) else 1
		_ptr += _dir
	if _ptr >= 0 and _ptr < cells.size():
		return cells[clampi(_ptr + _dir * LOOK, 0, cells.size() - 1)] if began else cells[_ptr]
	var i := nearest_open(pos, cells, inked)  # 끝까지 갔는데 안 풀렸다: 빈 데로 돌아가 메운다
	if i < 0:
		return Vector2.INF
	if not _back:
		_back = true
		c["back"] += 1
	return cells[i]


## 순수: 선 밖인가 (가장 가까운 마디가 OFF보다 멀다).
static func off_line(pos: Vector2, cells: PackedVector2Array) -> bool:
	for at in cells:
		if pos.distance_squared_to(at) <= OFF * OFF:
			return false
	return true


## 11판: 도토리 (덩굴 창 동안 영웅 자리에 떨어지는 둥근 예고 — 적 공격이 아니라 BotEyes에는 안 보인다). 떨어질 자리 안에 서 있으면
## 그 손의 react 뒤에 걸어서 비킨다. 비킬 방향 (없으면 ZERO). 덩굴을 긋는 손은 걷고 있어 거의 걸리지 않는다.
static func acorn_dir(boss: Enemy, p: Player, now: float) -> Vector2:
	var v: Object = boss.get_meta(META) as Object if boss != null and is_instance_valid(boss) and boss.has_meta(META) else null
	if v == null or float(v.get(&"bind_at")) < INF:
		return Vector2.ZERO
	var r := float((v.get(&"data") as Object).get(&"acorn_px")) + ACORN_PAD
	for a: Dictionary in Array(v.get(&"acorns")):
		var at: Vector2 = a["at"]
		var off := p.global_position - at
		if off.length() > r or not BotAnswerMove.noticed("acorn%.2f" % float(a["land"]), [roundi(float(a["land"]) * 100.0)], now):
			continue
		return off.normalized() if off.length_squared() > 1.0 else Vector2.RIGHT
	return Vector2.ZERO

