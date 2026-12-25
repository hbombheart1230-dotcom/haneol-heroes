class_name StarForms
extends RefCounted
## 성좌진을 다 그은 뒤의 끝마무리 (32): 완성 '거듭 별자리'(한 번 더 긋기) 대신 고른 변형 하나.

const STAR := preload("res://assets/vfx/star_burst.png")


static func picked(s: ConstellationSkill) -> bool:
	return s.pop_ratio > 0.0 or s.gather_ratio > 0.0


## 반환: 만든 그림 (없으면 null). 구역을 넘거나 쓰러지면 부른 쪽이 지운다.
static func finish(s: ConstellationSkill, ctx: SkillContext, pts: PackedVector2Array) -> Node2D:
	if not picked(s) or pts.is_empty() or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return null
	if s.gather_ratio <= 0.0:
		return StarPopFx.spawn(ctx, pts, roundi(s.damage * s.pop_ratio))
	var near: Array[Enemy] = []
	for p in pts:
		for en in ctx.enemies_in_radius(p, StarFormData.get_default().gather_reach):
			if not near.has(en):
				near.append(en)
	var foe := StrongestFoe.of(near)
	return StarGatherFx.spawn(ctx, pts, foe, roundi(s.damage * s.gather_ratio)) if foe else null
