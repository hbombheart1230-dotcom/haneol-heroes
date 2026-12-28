class_name TellDrift
extends RefCounted
## 예고 중 몸이 밀려나면 예고와 판정이 몸을 따라간다 (12-28 사용자 "왜 맞는지 모르게"): 밀린 적의 옛 자리에서 창·내려찍기가 나던 것.
## 끊지 않고 따라가는 까닭: 끊긴 뒤 다시 거는 예고는 안 끊긴다는 규칙(EnemyHits B1, rearm)을 밀치기로 뚫지 않게 — 충격파가 이미 이렇게 몸을 따라간다.
## 제 걸음(EnemySteer.busy)으로 가야 할 자리에서 EnemyAIData.tell_drift_px 넘게 벗어난 만큼만 옮긴다 (작은 움찔에 예고가 떨지 않게).
## 대장·사격·충격파(스스로 따라감)·뛰기·함께 깔린 표시가 있는 공격은 그대로.

const META := &"tell_drift"


## 이 틱에 moved만큼 움직였고 제 걸음은 plan이었다 (Enemy._physics_process, EnemyHalt.drift).
static func note(e: Enemy, went: Vector2, plan: Vector2 = Vector2.ZERO) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or not follows(e, a.data):
		return
	var s: Array = e.get_meta(META, [-1, Vector2.ZERO, Vector2.ZERO])
	if int(s[0]) != a.windup_serial or (a.data.track != null and not a.has_meta(AttackTrack.LOCKED)):  # 새 예고, 또는 아직 몸을 따라 겨누는 중
		s = [a.windup_serial, Vector2.ZERO, Vector2.ZERO]
	var sum: Vector2 = s[1] + pushed(went, plan)
	var moved := shift_of(sum, Enemy.ai_data().tell_drift_px)
	var step: Vector2 = moved - s[2]
	if step == Vector2.ZERO:
		e.set_meta(META, [a.windup_serial, sum, moved])
		return
	var p := MetaRef.valid(e.target) as Player
	var was_in := p != null and a.contains(p.global_position)
	var old := [a.aim_origin, a.target_point]
	a.aim_origin += step
	a.target_point += step
	var now_in := p != null and a.contains(p.global_position)
	if now_in and not was_in and a.windup_left() < Enemy.ai_data().tell_drift_read:  # 다 와서 영웅 발밑으로 옮겨 오지는 않는다 (볼 틈이 없다)
		a.aim_origin = old[0]
		a.target_point = old[1]
		e.set_meta(META, [a.windup_serial, sum, s[2]])
		return
	e.set_meta(META, [a.windup_serial, sum, moved])
	a._was_inside = a._was_inside and now_in  # 자리가 옮겨 간 것은 영웅이 빠져나간 것이 아니다
	EnemySteer.shift_leap(e, step)


static func follows(e: Enemy, d: EnemyAttackData) -> bool:
	return e.data != null and not e.data.is_boss and not d.leap and d.marks == null \
		and d.kind != EnemyAttackData.Kind.SHOOT and d.kind != EnemyAttackData.Kind.SHOCKWAVE


## 순수: 밀린 몫. 제 걸음을 덜 간 것(사람에 막힘·경직)은 밀린 것이 아니다 — 0~plan 줄에서 가장 가까운 점까지만 뺀다.
static func pushed(went: Vector2, plan: Vector2) -> Vector2:
	return went - Geometry2D.get_closest_point_to_segment(went, Vector2.ZERO, plan)


## 순수: 벗어난 거리 sum 가운데 옮길 몫 (free까지는 그대로).
static func shift_of(sum: Vector2, free: float) -> Vector2:
	return sum - sum.limit_length(free)
