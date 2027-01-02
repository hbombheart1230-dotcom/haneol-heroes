class_name SundialBreak
extends RefCounted
## 해시계 판이 깨질 때. 완성(40)이면 판 위의 모두를 크게 한 번 (SundialSkill.finale_share).
## 해시계 넓게 (32): 해시계 판 하나가 장마다 더 커지고, 바늘이 다 돌아 판이 깨질 때 조각이 더 멀리 튀며 (SkillVfxData.wide_scatter)
## 판 위의 떼를 한 번 더 친다 (해시계 피해 × break_share × 장 수, 적마다 한 번에 더해). 졸병은 날아가지 않고 제자리에서 크게 움찔한다. 대장·중장은 빼고 (넓게는 떼의 몫). 0장에는 없다. 새 그림·새 겹 없음.


## 발동 순간의 피해 배율 (반격 배율이 도중에 풀려도). 바늘이 돌기 전에 적는다: 가운데 적은 도는 순간 바로 맞아 배율이 풀린다.
static func mults_of(targets: Array[Enemy]) -> Dictionary:
	var out := {}
	for en in targets:
		out[en.get_instance_id()] = en._damage_mult
	return out


## 발동 순간의 배율을 지킨 피해: 맞은 뒤 배율이 풀렸어도 그때 몫 그대로. 누를 때 무적이던 적은 지금 배율 그대로.
static func kept(en: Enemy, dmg: int, mults: Dictionary) -> int:
	var was := float(mults.get(en.get_instance_id(), en._damage_mult))
	return roundi(dmg * was / en._damage_mult) if was > 0.0 and en._damage_mult > 0.0 else dmg


## big = 완성의 한 방 (0이면 없음), cards = 넓게 장 수, struck = 바늘에 정말 맞은 적 번호 (도는 동안 채워진다).
static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, mults: Dictionary, cards: int, big: int = 0, struck: Dictionary = {}) -> TickDelay:
	if (cards <= 0 or s.break_share <= 0.0) and big <= 0 or s.vfx_impact == null:
		return null
	var gen := SundialForms.zone_of(ctx)
	return TickDelay.after(ctx.world, s.vfx_impact.piece_sweep + s.break_after, func() -> void:
		if JeongForms.alive(ctx) and SundialForms.zone_of(ctx) == gen:  # 쓰러지거나 구역을 넘긴 뒤에는 치지 않는다
			strike(ctx, s, center, mults, cards, big, struck))


## 치는 적: 판 위의 모두. 완성의 한 방은 바늘의 몫을 옮긴 것이라, 바늘에 맞고 판 밖으로 나간 적도 받는다 (바늘처럼 쫓아간다, 걸어 나가 피하지 못하게).
static func _hit_by(ctx: SkillContext, s: SundialSkill, center: Vector2, struck: Dictionary, big: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	out.assign(ctx.enemies_in_radius(center, s.radius))
	if big > 0:
		for id: int in struck:
			var en := instance_from_id(id) as Enemy if is_instance_id_valid(id) else null
			if en and en.is_inside_tree() and not out.has(en):
				out.append(en)
	return out


static func strike(ctx: SkillContext, s: SundialSkill, center: Vector2, mults: Dictionary, cards: int, big: int = 0, struck: Dictionary = {}) -> void:
	var first := big <= 0
	var was := ctx.origin
	ctx.origin = center  # 튐과 젖힘도 판에서 바깥으로 (그사이 영웅이 내달렸어도)
	if big > 0:
		ImpactExtras.ripple(ctx, center, s.radius)
		Feedback.shake_to(s.finale_shake)
		if Feedback.instance:
			Feedback.instance.play(s.finale_sfx, 0.0)
	for en in _hit_by(ctx, s, center, struck, big):
		var boss := CritterSwat.is_boss_tier(en)
		if not en.health.is_alive() or en._damage_mult <= 0.0 or (boss and big <= 0):
			continue
		var dmg := roundi(big * s.crowd_share(en) + (0.0 if boss or en.global_position.distance_to(center) > s.radius + SkillContext.edge_of(en) else s.damage * s.break_share * cards))  # 넓게의 몫은 판 위에서만
		if not ctx.hit(en, maxi(kept(en, dmg, mults), 1), false):
			continue
		if en.reaction and not boss:  # 날리지 않고 제자리에서 크게 움찔: 가둔 떼를 유성·성좌진으로 이어 치기 좋은 것이 해시계의 맛
			en.reaction.swell(s.break_flinch, en.global_position - center)
		if first:
			SkillMultiHit.tick(ctx, en)  # 화면 밀림과 퍽은 한 번
			first = false
		else:
			HitImpact.on_enemy(en, ctx.from_pos(), SkillMultiHit.data().tick_step, ctx.spark_color(), ctx.hit_style())
	ctx.origin = was
