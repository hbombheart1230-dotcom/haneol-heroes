class_name BossSpacing
extends RefCounted
## 우두머리 거리 맞추기 (B, BossFeelData.spacing — 메인 12-08 사용자 승인): 광폭 중 every초마다, 영웅이 붙어 있으면(near 안)
## 뒤로 back_px, 멀면(far 밖) 영웅 keep px 앞까지 붉은 띠 예고 뒤 내닫고, 닿으면 바로 다음 공격 (쉬는 틈 0).
## 공격 예고·공격·회복 중, 따라붙는 내닫기·다른 내닫기 중엔 안 함.

const AT := &"spacing_at"


static func tick(e: Enemy) -> void:
	var d: BossSpacingData = e.data.boss_feel.spacing if e.data and e.data.boss_feel else null
	if d == null or e.health.is_dead() or not BossFrenzy.on(e) or e.attack == null:
		return
	var every := BossBreakoutData.at(d.every_by_mode, e.difficulty_mode)
	if every <= 0.0 or e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or e.attack.hold_left > 0.0:
		return
	if BossLeap.busy_of(e) or e.is_stunned() or e.phase_invuln > 0.0:
		return
	var chase := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
	if chase and chase.busy():
		return
	var now := EnemyAttack.now_sec()
	if not e.has_meta(AT):
		e.set_meta(AT, now)
		return
	if now - float(e.get_meta(AT)) < every:
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return
	var plan := move(e.global_position, p.global_position, d)
	if plan.is_empty():
		return
	e.set_meta(AT, now)
	BossLeap.of(e).start(plan[0], plan[1], d.windup, d.speed, BossLeap.Look.BAND, Callable(), _strike.bind(e))


## 순수 로직: [방향, 거리] (붙었으면 뒤로, 멀면 앞으로 keep 남기고, 그 사이면 []).
static func move(me: Vector2, hero: Vector2, d: BossSpacingData) -> Array:
	var to := hero - me
	var dist := to.length()
	if dist < 1.0:
		return [Vector2.UP, d.back_px]
	if dist <= d.near:
		return [-to / dist, d.back_px]
	if dist >= d.far:
		return [to / dist, minf(dist - d.keep, d.max_px)]
	return []


static func _strike(e: Enemy) -> void:
	if is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.READY:
		e.attack.hurry(0.0)  # 닿자마자 다음 공격
