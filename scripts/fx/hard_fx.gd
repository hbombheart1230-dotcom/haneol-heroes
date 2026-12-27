class_name HardFx
extends RefCounted
## 어려움 이상의 '하나 더' (33, HardFxData): 발톱 줄, 낫의 둘째 획, 잎 터짐. 대숲·접기·도토리·벌·덩굴은 제 그림이 on()을 읽는다.


static func on() -> bool:
	return SkillGrowthData.mode >= 1


## 치는 순간 (EnemyAttackFx.strike).
static func strike(e: Enemy, d: EnemyAttackData) -> void:
	if e == null or d == null or e.data == null or e.attack == null:
		return
	var h := HardFxData.data()
	var key := "%s/%s" % [e.data.id, BossElementFx.move_id(d)]
	var at := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	var aim := e.attack.aim_dir
	var claw := h.claws.get(key) as ScratchData
	if claw:
		claws(e.get_parent(), h, claw, d, on(), at, aim)
	if not on():
		return
	var last := h.last_cuts.get(key) as ScratchData
	if last and is_last(d):
		back_stroke(e, d, h, last, at, aim)
	var leaves := h.land_leaves.get(key) as ScratchData
	if leaves:  # 뛰어 내려앉은 뒤에
		var body: WeakRef = weakref(e)
		TickDelay.after(e.get_parent(), h.land_after, func() -> void:
			var boss := body.get_ref() as Enemy
			if boss:
				ScratchFx.burst(boss.get_parent(), leaves, boss.global_position))


## 예고 시작 (BossElementFx.windup).
static func windup(e: Enemy) -> void:
	if on() and e and e.data and e.attack and e.attack.data:
		var key := "%s/%s" % [e.data.id, BossElementFx.move_id(e.attack.data)]
		ScratchFx.burst(e.get_parent(), HardFxData.data().raise_leaves.get(key) as ScratchData, e.global_position + Vector2.UP * 40.0)


## 같은 이름의 연타 가운데 마지막 타인가.
static func is_last(d: EnemyAttackData) -> bool:
	return d.follow_up == null or BossElementFx.move_id(d.follow_up) != BossElementFx.move_id(d)


## 둘째 획: 보통 첫 획의 결 있는 붓(ElementStrokeData)을 그대로, 판정 띠의 1.3배 길이로 반대쪽에서 한 번 더. 끝에서 잎만 튄다.
static func back_stroke(e: Enemy, d: EnemyAttackData, h: HardFxData, leaves: ScratchData, at: Vector2, aim: Vector2) -> void:
	var brush := BossElementFx.band_brush(e.data.attack_fx, d)
	var f := Feedback.instance
	if brush == null or f == null or f.fx == null:
		return
	var back := brush.duplicate() as ElementStrokeData
	back.overrun = Vector2.ZERO
	back.start_k = h.back_start_k
	back.draw_on = h.back_draw
	var ax := d.long_axis(at, aim)
	var mid: Vector2 = ((ax[0] as Vector2) + (ax[1] as Vector2)) * 0.5
	var half: Vector2 = ((ax[1] as Vector2) - (ax[0] as Vector2)) * 0.5 * h.back_len
	var row := [mid + half, mid - half, ax[2]]
	for fx: ElementStrokeFx in BossElementFx.sweep(f.fx, back, [row], aim, FxWeightData.tier_of(e, d)):
		fx.delay += h.back_after
	var parent := e.get_parent()
	TickDelay.after(parent, h.back_after + back.draw_on, func() -> void:
		ScratchFx.burst(parent, leaves, mid - half))


## 맞는 자리 바닥을 비스듬히 가로지르는 먹 획. 가로 띠(기운 줄)는 겨눔의 옆으로 나란히, 곧은 돌진 띠는 겨눔을 따라 나란히.
## 획 사이 = 획 굵기만큼 띄움.
static func claws(parent: Node, h: HardFxData, c: ScratchData, d: EnemyAttackData, hard: bool, at: Vector2, aim: Vector2) -> void:
	var n := h.claw_lines.y if hard else h.claw_lines.x
	var wide := h.claw_px.y if hard else h.claw_px.x
	var fwd := aim.normalized()
	var side := fwd.orthogonal()
	var across := d.band_tilt_deg != 0.0 or d.kind == EnemyAttackData.Kind.CONE
	var turn := deg_to_rad(h.claw_deg if across else 90.0 - h.claw_deg)
	var way := fwd.rotated(turn)
	var length := h.claw_len if across else d.width / maxf(sin(turn), 0.1)
	var ax := d.long_axis(at, aim)
	var mid: Vector2 = ((ax[0] as Vector2) + (ax[1] as Vector2)) * 0.5 + (fwd * h.claw_push if across else Vector2.ZERO)
	var row := side if across else fwd
	var step := wide * 2.0 / maxf(absf(row.orthogonal().dot(way)), 0.1)
	for i in n:
		var centre := mid + row * step * (i - (n - 1) * 0.5)
		ScratchFx.play(parent, c, centre - way * length * 0.5, centre + way * length * 0.5, wide)
