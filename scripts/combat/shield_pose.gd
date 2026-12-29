class_name ShieldPose
extends RefCounted
## 모습만 남긴 방패 세우기 (12-29, 무리를 끈 신라 보통): 방패병이 영웅 앞에 스스로 멈춰 섰을 때만 방패를 쿵 세우고, 걷기 시작하면 바로 든다.
## 걸음·공격 차례·막는 앞면은 건드리지 않는다 (받는 피해가 그대로). 난수 없음.

const REST := &"shield_pose_rest"
const STILL := &"shield_pose_still"  # [선 때부터, 마지막으로 본 때]


static func tick(e: Enemy, now: float, d: ShieldMarchData) -> void:
	if ShieldMarch.holding(e, now):
		if e.velocity.length() > d.pose_walk:
			e.remove_meta(&"pose")
		return
	# velocity는 지난 틱의 것: 치고 나서·기절에서 깨어 막 걸으려는 때와 가르려고, 할 일 없이 pose_wait초 이어서 서 있어야 선 것
	if e.velocity.length() > d.pose_still or e.has_meta(&"pose") or e.attack == null or e.attack.is_busy() \
			or ShieldGrunt.is_down(e, now) or e.is_stunned() or e.health.is_dead():
		e.remove_meta(STILL)
		return
	var s: Array = e.get_meta(STILL, [now, now])
	var since: float = s[0] if now - float(s[1]) <= 0.1 else now
	e.set_meta(STILL, [since, now])
	if now - since < d.pose_wait or now < float(e.get_meta(REST, -INF)) or not is_instance_valid(e.target) \
			or e.global_position.distance_to(e.target.global_position) > d.plant_far:
		return
	e.set_meta(REST, now + d.pose_time + d.pose_rest)
	ShieldMarch.plant(e, now, d.pose_time)
