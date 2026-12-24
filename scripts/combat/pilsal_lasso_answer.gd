class_name PilsalLassoAnswer
extends RefCounted
## 필살 답 LASSO (갈로한 '올가미 감기', 12-22 사용자): 갈로한이 올가미를 영웅에게 걸고 끌어당길 힘을 모은다. 영웅은 밧줄을 끌고 갈로한 둘레를
## 크게 돌아 (어느 쪽이든) 다리에 감아 넘어뜨린다. 때리는 것은 아무 도움이 안 된다 — 붙어 패는 손(wrap_min_px 안)은 감기지 않는다.
## 감긴 정도는 막대 없이 1/3마다 다리에 조이는 고리 한 겹 + 휘청(PilsalLassoBody)과 땅의 달릴 길로 보인다 (PilsalLassoView). 난수 없음.

const META := &"pilsal_lasso"

var rule: PilsalAnswerData
var open_at := 0.0
var latched := false
var turned := 0.0  # 감긴 각 (라디안, 부호 = 도는 쪽)
var start_angle := 0.0  # 감기기 시작한 각: 늘 지금 각 − 감긴 각 (안쪽에서 헛돈 만큼 따라 옮겨, 밧줄과 길이 영웅에게서 이어진다)
var need := TAU * 2.0 / 3.0  # 다 감는 각 (라디안, 난이도마다)
var open_side := 1.0  # 달릴 길을 그어 보일 쪽 (더 멀리 돌 수 있는 쪽, 답은 어느 쪽이든)
var _last := 0.0
var _view: PilsalLassoView
var _wasted := 0.0  # 붙어서 헛돈 각
var _in_since := -1.0  # 안쪽에 들어온 때 (밖이면 -1)
var _was_at := 0.0  # 지난 틱 시각

const WASTE := 0.7  ## 붙어서 이만큼(라디안) 돌 때마다 까닭을 알린다


static func of(e: Enemy) -> PilsalLassoAnswer:
	return e.get_meta(META) as PilsalLassoAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var a := PilsalLassoAnswer.new()
	a.rule = d
	a.open_at = EnemyAttack.now_sec()
	a.need = deg_to_rad(maxf(d.wrap_deg_at(e.difficulty_mode), 1.0))
	e.set_meta(META, a)
	PilsalLassoBody.start(e)
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	var to := roomy(PilsalPushPlan.space_of(e, p), e.global_position, d.wrap_room_px)
	if to.distance_to(e.global_position) > 4.0:
		e._charge_to(to, 0.45)  # 끝에 붙어 있으면 둘레를 돌 수 있는 데로 물러선다
	a.open_side = roomy_side(PilsalPushPlan.space_of(e, p), to, (p.global_position - to).angle(), d.wrap_room_px, p.velocity)
	a._view = PilsalLassoView.make(e, a)


## 순수: from에서 가장 가까운, 둘레 r이 모두 걸을 수 있는 자리 (없으면 가장 많이 도는 자리).
static func roomy(s: PilsalPushPlan.Space, from: Vector2, r: float) -> Vector2:
	var best := from
	var best_n := _open(s, from, r)
	if best_n >= AROUND:
		return from
	for ring in range(1, 9):
		for i in 12:
			var at := from + Vector2.from_angle(TAU * i / 12.0) * ring * 40.0
			if not _free(s, at):
				continue
			var n := _open(s, at, r)
			if n > best_n:
				best_n = n
				best = at
		if best_n >= AROUND:
			break
	return best


const AROUND := 24


## 설 수 있는 곳: 전장 안 · 단단한 소품 밖.
static func _free(s: PilsalPushPlan.Space, at: Vector2) -> bool:
	if not WalkArea.contains(s.area, at):
		return false
	for c in s.rocks:
		if at.distance_to(Vector2(c.x, c.y)) < c.z + s.body_r:
			return false
	return true


## at 둘레 r에서 이어서 돌 수 있는 가장 긴 칸 수 (AROUND = 한 바퀴 다).
static func _open(s: PilsalPushPlan.Space, at: Vector2, r: float) -> int:
	var run := 0
	var most := 0
	for i in AROUND * 2:
		if _free(s, at + Vector2.from_angle(TAU * i / AROUND) * r):
			run += 1
			most = maxi(most, run)
		else:
			run = 0
	return mini(most, AROUND)


## 순수: from_angle에서 막히지 않고 더 멀리 돌 수 있는 쪽 (+1 = 각이 느는 쪽). 같으면 지금 가던 쪽.
static func roomy_side(s: PilsalPushPlan.Space, at: Vector2, from_angle: float, r: float, going: Vector2) -> float:
	var run := {1.0: 0, -1.0: 0}
	for way: float in run:
		while run[way] < AROUND and _free(s, at + Vector2.from_angle(from_angle + way * TAU * (run[way] + 1) / AROUND) * r):
			run[way] += 1
	if run[1.0] != run[-1.0]:
		return 1.0 if run[1.0] > run[-1.0] else -1.0
	return -1.0 if going.dot(Vector2.from_angle(from_angle).orthogonal()) > 0.0 else 1.0


## 순수: 한 틱 뒤 감긴 각. 안쪽(dist < min_px)이면 그대로.
static func wind(now: float, a0: float, a1: float, dist: float, min_px: float) -> float:
	return now if dist < min_px else now + wrapf(a1 - a0, -PI, PI)


## 감긴 몫 0~1.
func share() -> float:
	return clampf(absf(turned) / need, 0.0, 1.0)


func done() -> bool:
	return latched and share() >= 1.0


func tick(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	var off := p.global_position - e.global_position
	if not latched:
		if EnemyAttack.now_sec() - open_at >= rule.lasso_at + rule.lasso_flight:
			latched = true
			_last = off.angle()
			start_angle = _last
			if Feedback.instance:
				Feedback.instance.play(&"mat_blade", 0.0, 0.6)
				Feedback.instance.add_trauma(0.25, off.normalized())
		return
	if done():
		return  # 다 감김: 더 안 움직인다 (이 틱에 답이 끝남)
	var a := off.angle()
	turned = wind(turned, _last, a, off.length(), rule.wrap_min_px)
	_slip(off.length(), EnemyAttack.now_sec())
	_too_close(p, off.length(), absf(wrapf(a - _last, -PI, PI)))
	_last = a
	start_angle = a - turned
	var b := PilsalLassoBody.of(e)
	if b and b.wrap(layers(share()), off.x) and is_instance_valid(_view):
		_view.tug(b.tugs)


## 안쪽에 머물면 밧줄이 늘어져 천천히 풀린다 (메인 12-24: 둘레를 돌며 패는 손이 조금씩 모아 저절로 풀던 것). 잠깐 스친 것은 봐준다.
func _slip(dist: float, now: float) -> void:
	if dist >= rule.wrap_min_px:
		_in_since = -1.0
	elif _in_since < 0.0:
		_in_since = now
	elif now - _in_since > rule.wrap_slip_after:
		turned = slipped(turned, now - _was_at, rule.wrap_slip_deg)
	_was_at = now


## 순수: 안쪽에 dt초 더 머문 뒤 남은 각.
static func slipped(now_turned: float, dt: float, deg_per_sec: float) -> float:
	return move_toward(now_turned, 0.0, deg_to_rad(deg_per_sec) * maxf(dt, 0.0))


## 붙어서 돌면 안 감긴다: 그 까닭을 바로 (메인 12-24).
func _too_close(p: Player, dist: float, step: float) -> void:
	if dist >= rule.wrap_min_px:
		_wasted = 0.0
		return
	_wasted += step
	if _wasted < WASTE:
		return
	_wasted = -WASTE  # 다음 글은 두 배 돌고 나서
	PilsalWhy.say(rule, p.global_position + PilsalWhy.BELOW)


## 순수: 다리에 조인 겹 (1/3마다 하나).
static func layers(part: float) -> int:
	return clampi(floori(part * 3.0 + 0.001), 0, 3)


static func clear(e: Enemy) -> void:
	var a := of(e)
	var b := PilsalLassoBody.of(e)
	if b and a and a.done():
		b.fall()
	else:
		e.remove_meta(PilsalLassoBody.META)
	if a and is_instance_valid(a._view):
		a._view.release(a.done())
	e.remove_meta(META)
