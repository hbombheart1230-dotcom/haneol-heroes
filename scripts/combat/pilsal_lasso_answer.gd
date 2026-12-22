class_name PilsalLassoAnswer
extends RefCounted
## 필살 답 LASSO (갈로한 '올가미 감기', 12-22 사용자): 갈로한이 올가미를 영웅에게 걸고 끌어당길 힘을 모은다. 영웅은 밧줄을 끌고 갈로한 둘레를
## 크게 돌아 (어느 쪽이든) 다리에 감아 넘어뜨린다. 때리는 것은 아무 도움이 안 된다 — 붙어 패는 손(200px 안)은 감기지 않는다.
## 감긴 정도는 막대·고리 없이 다리에 감기는 밧줄로만 보인다 (PilsalLassoView). 난수 없음.

const META := &"pilsal_lasso"

var data: PilsalAnswerData
var open_at := 0.0
var latched := false
var turned := 0.0  # 감긴 각 (라디안, 부호 = 도는 쪽)
var start_angle := 0.0
var _last := 0.0
var _view: PilsalLassoView


static func of(e: Enemy) -> PilsalLassoAnswer:
	return e.get_meta(META) as PilsalLassoAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var a := PilsalLassoAnswer.new()
	a.data = d
	a.open_at = EnemyAttack.now_sec()
	e.set_meta(META, a)
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	var to := roomy(PilsalPushPlan.space_of(e, p), e.global_position, d.wrap_room_px)
	if to.distance_to(e.global_position) > 4.0:
		e._charge_to(to, 0.45)  # 끝에 붙어 있으면 둘레를 돌 수 있는 데로 물러선다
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


## 순수: 한 틱 뒤 감긴 각. 안쪽(dist < min_px)이면 그대로.
static func wind(now: float, a0: float, a1: float, dist: float, min_px: float) -> float:
	return now if dist < min_px else now + wrapf(a1 - a0, -PI, PI)


## 감긴 몫 0~1.
func share() -> float:
	return clampf(absf(turned) / deg_to_rad(maxf(data.wrap_deg, 1.0)), 0.0, 1.0)


func done() -> bool:
	return latched and share() >= 1.0


func tick(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	var off := p.global_position - e.global_position
	if not latched:
		if EnemyAttack.now_sec() - open_at >= data.lasso_at + data.lasso_flight:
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
	turned = wind(turned, _last, a, off.length(), data.wrap_min_px)
	_last = a


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a and is_instance_valid(a._view):
		a._view.release(a.done())
	e.remove_meta(META)
