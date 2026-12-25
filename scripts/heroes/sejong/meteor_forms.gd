class_name MeteorForms
extends RefCounted
## 유성이 떨어진 뒤의 끝마무리 (32): 완성 '떠도는 별' 그대로거나, 고른 변형이 그 자리를 대신한다 (함께 나오지 않는다).


static func finish(s: MeteorSkill, ctx: SkillContext, at: Vector2) -> void:
	if s.rain_ratio <= 0.0 and s.dive_ratio <= 0.0:
		s.orbit(ctx)
		return
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return
	if s.dive_ratio > 0.0:
		var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(at, StrongestFoe.PICK), at))
		if foe:
			StarDiveFx.spawn(ctx, s, foe, roundi(s.damage * s.dive_ratio), at)
	else:
		StarRainFx.spawn(ctx, s, at, roundi(s.damage * s.rain_ratio))
