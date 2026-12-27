class_name BossHitExtra
extends RefCounted
## 맞는 순간(BossHitFx)에 얹는 것 (33): 내려찍은 쪽으로 갈라지는 땅 (AxeSplitFx). 그림만.


static func after(n: BossHitFx, h: BossHitData, e: Enemy, at: Vector2, radius: float) -> void:
	if n == null or h == null or h.split == null:
		return
	var fr := EnemyAttackFx.frame_of(e.data, e.data.attack_fx)
	var more := fr != null and fr.tier(SkillGrowthData.mode, EnemyAttackFx.is_pilsal(e, e.attack.data)) >= 4  # 4단계: 곁금 하나 더, 한 번 더 벌어짐
	var way := at - e.global_position
	n.add_child(AxeSplitFx.make(h.split, at, way if way.length() > 1.0 else e.attack.aim_dir, radius, more))
