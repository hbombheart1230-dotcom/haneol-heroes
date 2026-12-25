class_name SundialBreak
extends RefCounted
## 해시계 넓게 (32): 해시계 판 하나가 장마다 더 커지고, 바늘이 다 돌아 판이 깨질 때 조각이 더 멀리 튀며 (SkillVfxData.wide_scatter)
## 판 위의 떼를 바깥으로 한 번 더 친다 (해시계 피해 × break_share × 장 수, 적마다 한 번, 장마다 더 멀리). 대장·중장은 빼고 (넓게는 떼의 몫). 0장에는 없다. 새 그림·새 겹 없음.


static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, targets: Array[Enemy], turns: int, cards: int) -> TickDelay:
	if cards <= 0 or s.break_share <= 0.0 or s.vfx_impact == null:
		return null
	var mults := {}  # 발동 순간의 피해 배율 (반격 배율이 도중에 풀려도, SundialSkill 뒤 바퀴와 같음)
	for en in targets:
		mults[en.get_instance_id()] = en._damage_mult
	return TickDelay.after(ctx.world, s.vfx_impact.piece_sweep * turns + s.break_after, func() -> void: strike(ctx, s, center, mults, cards))


static func strike(ctx: SkillContext, s: SundialSkill, center: Vector2, mults: Dictionary, cards: int) -> void:
	var first := true
	var was := ctx.origin
	ctx.origin = center  # 튐과 밀림도 판에서 바깥으로 (그사이 영웅이 내달렸어도)
	for en in ctx.enemies_in_radius(center, s.radius):
		var now: float = en._damage_mult
		if not en.health.is_alive() or now <= 0.0 or en.data.is_boss or en.data.boss_feel != null:
			continue
		var k: float = mults.get(en.get_instance_id(), now)
		if k <= 0.0:  # 누를 때 무적이던 적은 지금 배율 그대로
			k = now
		if not ctx.hit(en, maxi(roundi(s.damage * s.break_share * cards * k / now), 1), false):
			continue
		var px := minf(s.break_launch + s.break_launch_per_card * cards, s.radius - en.global_position.distance_to(center))
		if en.health.is_alive() and px > 8.0:  # 판 끝까지만: 가둔 떼가 판 밖으로 나가 다음 기술(유성·성좌진)이 헛나가지 않게
			ComboSteps.push_out(en, center, px, 0.0)
		if first:
			SkillMultiHit.tick(ctx, en)  # 화면 밀림과 퍽은 한 번
			first = false
		else:
			HitImpact.on_enemy(en, ctx.from_pos(), SkillMultiHit.data().tick_step, ctx.spark_color(), ctx.hit_style())
	ctx.origin = was
