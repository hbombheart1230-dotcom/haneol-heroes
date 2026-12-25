class_name SundialForms
extends RefCounted
## 해시계의 바늘이 다 돌고 판이 깨진 뒤의 끝마무리 (32): 완성 '남는 그늘' 대신 고른 변형 하나.


static func picked(s: SundialSkill) -> bool:
	return s.turn_ratio > 0.0 or s.stab_ratio > 0.0


## 마지막 바퀴가 끝나면 finish. 그 사이 구역을 넘거나 쓰러지면 나오지 않는다.
static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, turns: int) -> TickDelay:
	var sweep := s.vfx_impact.piece_sweep if s.vfx_impact else 0.9
	return TickDelay.after(ctx.world, sweep * turns + SundialFormData.get_default().wait, func() -> void: finish(ctx, s, center))


static func finish(ctx: SkillContext, s: SundialSkill, center: Vector2) -> Node2D:
	if ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
		return null
	if s.turn_ratio > 0.0:
		return SundialTurnFx.spawn(ctx, s, center, roundi(s.damage * s.turn_ratio))
	var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(center, StrongestFoe.PICK), center))
	return SundialStabFx.spawn(ctx, s, center, foe, roundi(s.damage * s.stab_ratio)) if foe else null
