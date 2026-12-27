class_name HardFx
extends RefCounted
## 어려움 이상의 '하나 더' (33, HardFxData): 잎 터짐. 대숲·접기·도토리·벌·덩굴은 제 그림이 on()을 읽는다.


static func on() -> bool:
	return SkillGrowthData.mode >= 1


## 치는 순간 (EnemyAttackFx.strike).
static func strike(e: Enemy, d: EnemyAttackData) -> void:
	if e == null or d == null or e.data == null or e.attack == null:
		return
	if not on():
		return
	var h := HardFxData.data()
	var key := "%s/%s" % [e.data.id, BossElementFx.move_id(d)]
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
