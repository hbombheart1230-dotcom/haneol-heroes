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
		claws(e.get_parent(), h, claw, d, h.claw_lines.y if on() else h.claw_lines.x, 1.0, at, aim)
		if on():
			var who: WeakRef = weakref(e)
			TickDelay.after(e.get_parent(), h.again_at, func() -> void:
				var body := who.get_ref() as Enemy
				if body:
					claws(body.get_parent(), h, claw, d, h.claw_lines.y, h.again_spread, at, aim))
	if not on():
		return
	var last := h.last_cuts.get(key) as ScratchData
	if last and is_last(d):
		var ax := d.long_axis(at, aim)
		ScratchFx.play(e.get_parent(), last, ax[0], ax[1], float(ax[2]))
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


## 몸에 안 가리는 바깥쪽을 쓸고 가는 쪽으로 길게 긁은 발톱 줄 n개 (맞는 자리 안). spread = 줄 사이 배율.
static func claws(parent: Node, h: HardFxData, c: ScratchData, d: EnemyAttackData, n: int, spread: float, at: Vector2, aim: Vector2) -> void:
	var reach := d.radius if d.kind == EnemyAttackData.Kind.CONE else d.length
	var wide := d.radius if d.kind == EnemyAttackData.Kind.CONE else d.width
	var along := HeroBlow.blade_dir(aim, d.sweep_side if d.sweep_side != 0 else 1) * wide * 0.48
	for i in n:
		var mid := at + aim * reach * (h.claw_at + h.claw_gap * spread * (i - (n - 1) * 0.5))
		ScratchFx.play(parent, c, mid - along, mid + along, wide)
