class_name JeongForms
extends RefCounted
## 정음진 고리의 끝마무리 (32): 완성 '스물여덟 자' 그대로거나, 고른 변형이 그 자리를 대신한다 (함께 나오지 않는다).


## 끝마무리가 있나 (고리에 finale을 거는 때).
static func has_finish(s: JeongeumSkill) -> bool:
	return s.burst_glyphs > 0 or s.gale_ratio > 0.0 or s.stamp_ratio > 0.0


## 고리에 끝마무리를 건다: 다 돌았을 때, 그리고 우두머리급이 떨쳐 깼을 때.
static func arm(o: OrbitGlyphs, s: JeongeumSkill, ctx: SkillContext) -> void:
	o.finale = func(at: Vector2) -> void:
		if not o.finale.is_valid():  # 마지막 끝마무리가 나간 고리는 스러지는 사이 떨쳐져도 또 찍지 않는다
			o.on_shaken = Callable()
		finish(s, ctx, at)
	o.on_shaken = func(by: Enemy) -> void: shaken(s, ctx, by)


## 떨쳐 깨져도 찍히는 글자는 떨친 그 적에게 한 번, 피해는 stamp_shaken 몫 (메인 12-26). 묶거나 끌지 않고, 늦게 비키면 빗나간다.
static func shaken(s: JeongeumSkill, ctx: SkillContext, by: Enemy) -> void:
	if s.stamp_ratio <= 0.0 or not alive(ctx):
		return
	StampLetterFx.spawn(ctx, by, roundi(s.damage * s.stamp_ratio * JeongFormData.get_default().stamp_shaken), s.over_z if s.over_z >= 0 else 5, by.global_position)


static func finish(s: JeongeumSkill, ctx: SkillContext, at: Vector2) -> void:
	if s.gale_ratio <= 0.0 and s.stamp_ratio <= 0.0:
		s.burst(ctx, at)
		return
	if not alive(ctx):
		return
	if s.stamp_ratio > 0.0:
		var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(at, reach(s)), at))
		if foe:
			StampLetterFx.spawn(ctx, foe, roundi(s.damage * s.stamp_ratio), s.over_z if s.over_z >= 0 else 5, at)
	else:
		GaleLettersFx.spawn(ctx, s.letters, at, roundi(s.damage * s.gale_ratio))


## 변형이 아직 칠 수 있나: 영웅이 서 있는 동안만 (쓰러진 뒤에는 나오지도 치지도 않는다).
static func alive(ctx: SkillContext) -> bool:
	return ctx != null and ctx.player != null and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead()


## 가장 센 적을 찾는 넓이: 보이는 글자 줄의 끝까지.
static func reach(s: JeongeumSkill) -> float:
	return maxf(s.radius + s.band_reach, s.outer_radius + s.glyph_hit_radius)


## 세종 변형의 한 타: 화면 밖의 적은 안 맞는다 (고른 뒤 때리기 전에 나간 적도). 우두머리급은 피해만 (도는 글자의 boss_soft와 같게: 4타마다 나와 대장을 묶지 않게).
static func strike(ctx: SkillContext, en: Enemy, damage: int, last: bool) -> bool:
	if not is_instance_valid(en) or not en.health.is_alive() or not StrongestFoe.seen(en):
		return false
	en.soft_hit = CritterSwat.is_boss_tier(en)
	var ok := ctx.tick_hit(en, damage, last and not en.soft_hit)
	en.soft_hit = false
	return ok
