class_name HardFx
extends RefCounted
## 어려움 이상의 '하나 더' (33, HardFxData): 치는 순간의 발톱 줄과 낫의 둘째 획. 대숲·접기·도토리·벌·덩굴은 제 그림이 on()을 읽는다.


static func on() -> bool:
	return SkillGrowthData.mode >= 1


## 치는 순간 (EnemyAttackFx.strike).
static func strike(e: Enemy, d: EnemyAttackData) -> void:
	var f := Feedback.instance
	if e == null or d == null or e.data == null or e.attack == null or f == null or f.fx == null:
		return
	var h := HardFxData.data()
	var key := "%s/%s" % [e.data.id, BossElementFx.move_id(d)]
	var claw := h.claws.get(key) as BladeCutData
	if claw:
		claws(f.fx, h, claw, e, d, h.claw_lines.y if on() else h.claw_lines.x, 1.0)
		if on():
			var who: WeakRef = weakref(e)
			var at := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
			var aim := e.attack.aim_dir
			TickDelay.after(f.fx, h.again_at, func() -> void:
				var body := who.get_ref() as Enemy
				if body:
					claws(f.fx, h, claw, body, d, h.claw_lines.y, h.again_spread, at, aim))
	var last := h.last_cuts.get(key) as BladeCutData
	if last and on() and is_last(d):
		var ax := d.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, e.attack.aim_dir)
		BladeCutFx.play(f.fx, last, ax[0], ax[1], float(ax[2]), e.attack.aim_dir)


## 같은 이름의 연타 가운데 마지막 타인가.
static func is_last(d: EnemyAttackData) -> bool:
	return d.follow_up == null or BossElementFx.move_id(d.follow_up) != BossElementFx.move_id(d)


## 맞는 띠(또는 부채)를 따라 나란한 발톱 줄 n개. spread = 줄 사이 배율.
static func claws(parent: Node, h: HardFxData, c: BladeCutData, e: Enemy, d: EnemyAttackData, n: int, spread: float,
		origin: Vector2 = Vector2.INF, way: Vector2 = Vector2.INF) -> void:
	var at := origin if origin.is_finite() else (e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position)
	var aim := way if way.is_finite() else e.attack.aim_dir
	if d.kind == EnemyAttackData.Kind.CONE:
		for i in n:
			BladeCutFx.cone(parent, c, at, aim, d.radius * clampf(1.0 - h.claw_gap * spread * i, 0.2, 1.0), d.angle_degrees, 1.0)
		return
	var ax := d.long_axis(at, aim)
	var from: Vector2 = ax[0]
	var to: Vector2 = ax[1]
	var wide := float(ax[2])
	var side := (to - from).orthogonal().normalized()
	for i in n:
		var off := side * wide * h.claw_gap * spread * (i - (n - 1) * 0.5)
		BladeCutFx.play(parent, c, from + off, to + off, wide * h.claw_wide, aim)
