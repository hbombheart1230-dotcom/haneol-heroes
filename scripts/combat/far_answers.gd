class_name FarAnswers
extends RefCounted
## 먼 데서 맞음에 답하기 (세종 나안, 메인 12-16 "먼 데서 안전하게 깎음"): 영웅이 far_px보다 멀 때 맞으면 answer_time초 동안
##   FAR_RUSH  : 영웅 쪽으로 곧장, 잠깐 빠르게 (Enemy.boost) — 발밑 먼지 (hoof_dust).
##   FAR_SHIELD: 방패를 앞세워 곧장 다가오며 앞에서 오는 평타 글자를 막는다 (막힘·둔탁한 소리, 목책 막기와 같은 길).
##   FAR_DUCK  : 몸을 낮추고 옆으로 흩어진다 — 곁의 같은 성질 적도 함께 (한 번에 번짐에 덜 걸리게).
## 수치(체력·피해·사거리)는 그대로, 움직임·막기만. 빨강 없음 (막힘 글자·먼지·몸 낮춤).
## 켜는 곳: 세종 전장 셋의 StageTheme.grunt_traits (for_ids, 보통 normal_from_wave 1).

const AT := &"far_hit_at"
const DUST_PATH := "res://data/vfx/enemy/hoof_dust.tres"


static func _now() -> float:
	return EnemyAttack.now_sec()


static func _far_trait(e: Enemy) -> EnemyTraitData:
	for t in EnemyTraits.active(e):
		if t.kind == EnemyTraitData.Kind.FAR_RUSH or t.kind == EnemyTraitData.Kind.FAR_SHIELD or t.kind == EnemyTraitData.Kind.FAR_DUCK:
			return t
	return null


## 맞았을 때 (EnemyDamage.on_damaged): 영웅이 멀면 답을 켠다 (이미 켜져 있으면 늘리지 않음 — 계속 맞아도 한 번씩).
static func on_damaged(e: Enemy) -> void:
	if e.data == null or e.target == null or not is_instance_valid(e.target) or e.health.is_dead():
		return
	var t := _far_trait(e)
	if t == null or e.global_position.distance_to(e.target.global_position) < t.far_px or not ready(e, t):
		return
	_start(e, t)
	if t.kind == EnemyTraitData.Kind.FAR_DUCK:  # 곁의 같은 성질도 함께 흩어진다
		for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
			var o := n as Enemy
			if o and o != e and o.data and not o.health.is_dead() and o.global_position.distance_to(e.global_position) < t.duck_radius:
				var ot := _far_trait(o)
				if ot and ot.kind == EnemyTraitData.Kind.FAR_DUCK and ready(o, ot):
					_start(o, ot)


static func _start(e: Enemy, t: EnemyTraitData) -> void:
	e.set_meta(AT, _now())
	match t.kind:
		EnemyTraitData.Kind.FAR_RUSH:
			e.boost(t.rush_mult, t.answer_time)
			Feedback.vfx_burst(_dust(), e.global_position, (e.global_position - e.target.global_position).normalized())
		EnemyTraitData.Kind.FAR_DUCK:
			if e.sprite:  # 몸을 낮춤 (잠깐 납작하게)
				var base := e.sprite.scale
				var tw := e.sprite.create_tween()
				tw.tween_property(e.sprite, "scale", Vector2(base.x * 1.08, base.y * 0.8), 0.08)
				tw.tween_property(e.sprite, "scale", base, 0.25).set_delay(0.2)


## 다시 답할 수 있나 (답 + 쉬는 시간이 지났나).
static func ready(e: Enemy, t: EnemyTraitData) -> bool:
	return not e.has_meta(AT) or _now() - float(e.get_meta(AT)) >= t.answer_time + t.answer_cooldown


## 먼 데서 맞고 내달아 온 졸병인가 (다시 답할 수 있을 때까지): 줄에서 차례를 기다리지 않고 닿으면 친다 (GruntSquads, EnemySteer.sense).
static func rushing(e: Enemy) -> bool:
	if not e.has_meta(AT) or e.data == null:
		return false
	var t := _far_trait(e)
	return t != null and t.kind != EnemyTraitData.Kind.FAR_DUCK and not ready(e, t)


static func active(e: Enemy, t: EnemyTraitData) -> bool:
	return e.has_meta(AT) and _now() - float(e.get_meta(AT)) < t.answer_time


## 걸음 (EnemyTraits.adjust): 답이 켜져 있으면 바꾼 chase, 아니면 그대로.
static func steer(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	if not active(e, t) or (e.attack and e.attack.is_busy()):
		return chase
	var to := e.target.global_position - e.global_position
	if to.length_squared() < 1.0:
		return chase
	var dir := to.normalized()
	match t.kind:
		EnemyTraitData.Kind.FAR_RUSH, EnemyTraitData.Kind.FAR_SHIELD:
			return dir * e.data.move_speed * (t.shield_speed_mult if t.kind == EnemyTraitData.Kind.FAR_SHIELD else 1.0)
		EnemyTraitData.Kind.FAR_DUCK:
			var side := 1.0 if e._seed_id() % 2 == 0 else -1.0
			return (dir.orthogonal() * side + dir * t.duck_forward).normalized() * e.data.move_speed * t.duck_mult
	return chase


## 평타 탄이 닿을 때 (Projectile._on_area_entered): 방패 답이 켜져 있고 탄이 앞에서 오면 막는다.
## dir = 탄이 나는 쪽. 앞 = 적 → 영웅 쪽에서 shield_front_deg/2 안.
static func shield_blocks(e: Enemy, dir: Vector2) -> bool:
	if e == null or e.data == null or e.target == null or not is_instance_valid(e.target) or e.health.is_dead():
		return false
	var t := _far_trait(e)
	if t == null or t.kind != EnemyTraitData.Kind.FAR_SHIELD or not active(e, t):
		return false
	var front := (e.target.global_position - e.global_position).normalized()
	return dir.normalized().dot(-front) >= cos(deg_to_rad(t.shield_front_deg * 0.5))


## 처음 쓸 때 읽는다 (preload면 자료 → 그 스크립트 → … → 여기로 도는 읽기 고리: 편집기 가져오기 오류 133줄, 12-24. tools/ci/preload_cycles.py)
static var _kept_dust: SkillVfxData


static func _dust() -> SkillVfxData:
	if _kept_dust == null:
		_kept_dust = load(DUST_PATH)
	return _kept_dust
