class_name SundialBreak
extends RefCounted
## 해시계 넓게 (32): 해시계 판 하나가 장마다 더 커지고, 바늘이 다 돌아 판이 깨질 때 조각이 더 멀리 튀며 (SkillVfxData.wide_scatter)
## 판 위의 떼를 한 번 더 친다 (해시계 피해 × break_share × 장 수, 적마다 한 번). 졸병은 날아가지 않고 제자리에서 크게 움찔한다. 대장·중장은 빼고 (넓게는 떼의 몫). 0장에는 없다. 새 그림·새 겹 없음.


## 발동 순간의 피해 배율 (반격 배율이 도중에 풀려도). 바늘이 돌기 전에 적는다: 가운데 적은 도는 순간 바로 맞아 배율이 풀린다.
static func mults_of(targets: Array[Enemy]) -> Dictionary:
	var out := {}
	for en in targets:
		out[en.get_instance_id()] = en._damage_mult
	return out


static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, mults: Dictionary, turns: int, cards: int) -> TickDelay:
	if cards <= 0 or s.break_share <= 0.0 or s.vfx_impact == null:
		return null
	var gen := SundialForms.zone_of(ctx)
	return TickDelay.after(ctx.world, s.vfx_impact.piece_sweep * turns + s.break_after, func() -> void:
		if JeongForms.alive(ctx) and SundialForms.zone_of(ctx) == gen:  # 쓰러지거나 구역을 넘긴 뒤에는 치지 않는다
			strike(ctx, s, center, mults, cards))


static func strike(ctx: SkillContext, s: SundialSkill, center: Vector2, mults: Dictionary, cards: int) -> void:
	var first := true
	var was := ctx.origin
	ctx.origin = center  # 튐과 젖힘도 판에서 바깥으로 (그사이 영웅이 내달렸어도)
	for en in ctx.enemies_in_radius(center, s.radius):
		var now: float = en._damage_mult
		if not en.health.is_alive() or now <= 0.0 or en.data.is_boss or en.data.boss_feel != null:
			continue
		var k: float = mults.get(en.get_instance_id(), now)
		if k <= 0.0:  # 누를 때 무적이던 적은 지금 배율 그대로
			k = now
		if not ctx.hit(en, maxi(roundi(s.damage * s.break_share * cards * k / now), 1), false):
			continue
		if en.reaction:  # 날리지 않고 제자리에서 크게 움찔: 가둔 떼를 유성·성좌진으로 이어 치기 좋은 것이 해시계의 맛
			en.reaction.swell(s.break_flinch, en.global_position - center)
		if first:
			SkillMultiHit.tick(ctx, en)  # 화면 밀림과 퍽은 한 번
			first = false
		else:
			HitImpact.on_enemy(en, ctx.from_pos(), SkillMultiHit.data().tick_step, ctx.spark_color(), ctx.hit_style())
	ctx.origin = was
