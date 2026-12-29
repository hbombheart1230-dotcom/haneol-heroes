class_name ShieldPose
extends RefCounted
## 모습만 남긴 방패 세우기 (12-29, 무리를 끈 신라 보통): 방패병이 영웅 앞에 스스로 멈춰 섰을 때만 방패를 쿵 세우고, 걷기 시작하면 바로 든다.
## 걸음·공격 차례·막는 앞면은 건드리지 않는다 (받는 피해가 그대로). 난수 없음.

const REST := &"shield_pose_rest"


static func tick(e: Enemy, now: float, d: ShieldMarchData) -> void:
	if ShieldMarch.holding(e, now):
		if e.velocity.length() > d.pose_walk:
			e.remove_meta(&"pose")
		return
	if e.velocity.length() > d.pose_still or now < float(e.get_meta(REST, -INF)) or e.has_meta(&"pose") or e.attack == null or e.attack.is_busy() \
			or ShieldGrunt.is_down(e, now) or e.is_stunned() or e.health.is_dead() or not is_instance_valid(e.target) \
			or e.global_position.distance_to(e.target.global_position) > d.plant_far:
		return
	e.set_meta(REST, now + d.pose_time + d.pose_rest)
	ShieldMarch.plant(e, now, d.pose_time)
