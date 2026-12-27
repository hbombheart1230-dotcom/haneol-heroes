class_name BotTrapLure
extends RefCounted
## 손 봇 11판 (12-24): 이만주의 새 답 (빌드 26, PilsalTrapAnswer '덫으로 꾀어 내닫아 피하기'). 아는 손만 (BotAnswerMove.tick):
##  1. 벌어진 덫이 보이면 (그 손의 react 뒤) 가장 가까운 덫 곁으로 걸어가 선다 — 덫 그림 안쪽 STAND px [짐작: 그림에서 '곁'으로 보이는 거리].
##  2. 이만주가 뛰어오르면 ('지금!' 외침과 몸이 뜨는 것이 보임) 그 손의 react 뒤에 빠질 쪽으로 내닫는다 (방향 오차 = aim_err).
##     어려움부터 있는 움찔(몸만 내밂)에는 내닫지 않는다 — 다만 처음 보는 판에서는 속을 수 있다 (BotFirstSight: 움찔에 내달아 버린다).
## 게임이 봇·도구에 열어 둔 것만 읽는다: lure_spot() · leaping() · feint_at (움찔이 시작되는 때 = 몸이 나오는 것이 보이는 때).
## 덫이 밝아지는 데 걸리는 시간, 도약이 닿는 반지름, 뛸 때는 읽지 않는다. 클래스가 없는 빌드(25 이하)에서도 읽히게 표시(meta) 이름으로 읽는다.

const META := &"pilsal_trap"
const PLAN := "res://scripts/combat/hunt_trap_plan.gd"
const STAND := 70.0
const DASH_FROM := 260.0

static var _id := 0
static var _leap_n := 0
static var _was_leap := false
static var _go_at := INF
static var _fooled := false
static var c := {}


static func reset() -> void:
	c = {"n": 0, "leaps": 0, "dash": 0, "fooled": 0, "late": 0}
	_id = 0
	_leap_n = 0
	_was_leap = false
	_go_at = INF
	_fooled = false


## 순수: 걸을 방향 (덫 곁 STAND 안이면 선다).
static func walk_to(pos: Vector2, spot: Vector2) -> Vector2:
	var off := spot - pos
	return Vector2.ZERO if off.length() <= STAND else off.normalized()


## 내달아 빠질 쪽: 게임의 PilsalTrapAnswer.escape와 같은 셈 (HuntTrapPlan)에 대장의 자리만 봇이 아는 자리로. 도움 함수를 그대로 부르면 화면 밖 대장의 참자리를 읽었다 (12-26).
static func _escape(t: Object, boss: Enemy, p: Player) -> Vector2:
	var s := PilsalPushPlan.space_of(boss, p)
	if s.boss.is_finite():
		s.boss = BotSight.at(boss)
	return (load(PLAN) as GDScript).call(&"escape", p.global_position, BotSight.at(boss), float((t.get(&"d") as Object).get(&"leap_r")) + 60.0,
		PilsalAnswerSpots.view_rect(), s)


static func tick(boss: Enemy, p: Player, now: float) -> bool:
	if c.is_empty():
		reset()
	var t: Object = boss.get_meta(META) as Object if boss.has_meta(META) else null
	if t == null or not t.has_method(&"lure_spot"):
		return false
	if t.get_instance_id() != _id:
		_id = t.get_instance_id()
		_leap_n = 0
		_was_leap = false
		_go_at = INF
		c["n"] += 1
	if not BotAnswerMove.noticed("trap%d" % _id, [BotAnswer.windows, 0], now):
		return false  # 덫을 아직 못 알아챘다: 평소대로
	var pos := p.global_position
	var leap := bool(t.call(&"leaping"))
	if leap and not _was_leap:  # 뛰어올랐다
		_leap_n += 1
		c["leaps"] += 1
		var re: Array = BotAnswerMove._react()
		_go_at = now + BotRng.range_f(&"trap_react", [BotAnswer.windows, _leap_n], float(re[0]), float(re[1]))
		_fooled = false
	elif not leap and _was_leap:
		_go_at = INF
	_was_leap = leap
	var feint := float(t.get(&"feint_at"))
	if not leap and not _fooled and now >= feint and now < feint + 0.3 and not BotLift.wait() and BotFirstSight.wrong("덫 움찔", [BotAnswer.windows, _leap_n, 9]):
		_fooled = true  # 움찔에 속았다: 내달아 버린다 (게임이 노림마다 내닫기 한 칸은 채워 준다)
		c["fooled"] += 1
		BotLift.dash(p, BotAnswerMove.aim(_escape(t, boss, p), [BotAnswer.windows, _leap_n, 8]))
		return true
	if leap:
		if now >= _go_at and not p.is_dashing():
			if BotLift.dash(p, BotAnswerMove.aim(_escape(t, boss, p), [BotAnswer.windows, _leap_n, 1])):
				c["dash"] += 1
				_go_at = INF
			else:
				c["late"] += 1
				p.set_move_input(_escape(t, boss, p))  # 내닫기가 없다: 걸어서라도
		elif _go_at < INF:
			p.set_move_input(Vector2.ZERO)
		return true
	var spot: Vector2 = t.call(&"lure_spot", pos)
	p.set_move_input(walk_to(pos, spot))
	return true
