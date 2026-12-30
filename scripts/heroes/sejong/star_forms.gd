class_name StarForms
extends RefCounted
## 성좌진을 다 그은 뒤의 끝마무리 (32): 완성 '거듭 별자리'(한 번 더 긋기) 대신 고른 변형 하나.


static func picked(s: ConstellationSkill) -> bool:
	return s.pop_ratio > 0.0 or s.gather_ratio > 0.0


## 두 줄을 다 채운 성좌진인가 (변형을 골라도 참). 완성은 맞은 적의 금빛 살과 갈색 조각 없이, 흰 붓빛은 별 줄 위에만 —
## 주인공은 떨어지는 별과 마지막 금 고리 (메인 12-26 '한때 큰 획 하나'). 짝패가 거듭 긋기를 빼도 그대로.
static func finished(s: ConstellationSkill) -> bool:
	return SkillRows.packed(s.vfx_level) and mini(SkillRows.wide_of(s.vfx_level), SkillRows.many_of(s.vfx_level)) >= SkillRows.full()


## 별 줄에 맞은 적이 받는 피해: 졸병만 넓게 장 수의 line_by_wide배, 거듭 긋는 완성은 line_crowd배 더 (줄이 가늘어진 몫, 메인 12-26).
static func line_k(s: ConstellationSkill, en: Enemy) -> float:
	if not SkillRows.packed(s.vfx_level) or StrongestFoe.rank(en) > 0:  # 줄에서 안 벗어나는 대장 혼자면 폭이 줄어도 그대로 맞는다
		return boss_k(s, en)
	var d0 := StarFormData.get_default()
	var k := d0.line_by_wide[mini(SkillRows.wide_of(s.vfx_level), d0.line_by_wide.size() - 1)]
	if finished(s) and not picked(s):
		k *= d0.line_crowd
	return k


## 대장과 중장이 받는 몫 (넓게 장 수마다). 졸병과 정예, 0장은 1.
static func boss_k(s: ConstellationSkill, en: Enemy) -> float:
	return boss_share(s) if StrongestFoe.rank(en) >= 2 else 1.0


static func boss_share(s: ConstellationSkill) -> float:
	var by := StarFormData.get_default().boss_by_wide
	return by[mini(SkillRows.wide_of(s.vfx_level), by.size() - 1)] if SkillRows.packed(s.vfx_level) else 1.0


## 남는 별자리(갈라진 땅)의 맞는 폭: 별 줄 폭에서 떼어 따로 자란다.
static func seam_width(s: ConstellationSkill) -> float:
	if not GlyphRows.picked(s.vfx_level):
		return s.line_width
	var by := StarFormData.get_default().seam_by_wide
	return maxf(s.line_width, by[mini(SkillRows.wide_of(s.vfx_level), by.size() - 1)])


## 같은 몫을 여러 타에.
static func line_share(s: ConstellationSkill, en: Enemy, dmg: PackedInt32Array) -> PackedInt32Array:
	var k := line_k(s, en)
	var out := PackedInt32Array()
	for d in dmg:
		out.append(roundi(d * k))
	return out


## 별 사이 진한 가운데 줄의 굵기 (FxLayer 붓 획 폭: 그려지는 폭은 2.4배, 그 절반쯤이 진하다). 0장은 29 그대로.
static func core_px(s: ConstellationSkill) -> float:
	if s.core_share <= 0.0 or not GlyphRows.picked(s.vfx_level):
		return s.line_core * s.thick()
	return (s.line_width + s.line_edge_px * 2.0) * s.core_share / 1.2


## 같은 줄의 빛 띠 (ConstellationLightData) 굵기 배율 (붓 줄이면 그 반 굵기 px): 띠의 절반쯤이 흰 심이라 그 심이 같은 몫이 되게.
static func link_k(s: ConstellationSkill) -> float:
	if s.link_light and s.link_light.stroke_life > 0.0:
		var got := (SkillRows.wide_of(s.vfx_level) + SkillRows.many_of(s.vfx_level)) / float(maxi(SkillRows.full() * 2, 1)) if SkillRows.packed(s.vfx_level) else 0.0
		return lerpf(s.link_light.stroke_px.x, s.link_light.stroke_px.y, clampf(got, 0.0, 1.0))  # 붓 줄의 반 굵기(px): 완성이 가장 굵다
	if s.core_share <= 0.0 or s.link_light == null or not GlyphRows.picked(s.vfx_level):
		return s.thick()
	return (s.line_width + s.line_edge_px * 2.0) * s.core_share * 2.0 / s.link_light.link_width


## 변형의 한 방이 터졌나 (갈라진 땅이 그때 한 번 더 빛난다).
static func landed(form: Node2D) -> bool:
	return (form as StarGatherFx).struck if form is StarGatherFx else form is StarPopFx and (form as StarPopFx).popped


## 반환: 만든 그림 (없으면 null). 구역을 넘거나 쓰러지면 부른 쪽이 지운다.
static func finish(s: ConstellationSkill, ctx: SkillContext, pts: PackedVector2Array) -> Node2D:
	if not picked(s) or pts.is_empty() or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return null
	if s.gather_ratio <= 0.0:
		return StarPopFx.spawn(ctx, pts, roundi(s.damage * s.pop_ratio), boss_share(s))
	var near: Array[Enemy] = []
	for p in pts:
		for en in ctx.enemies_in_radius(p, StarFormData.get_default().gather_reach):
			if not near.has(en):
				near.append(en)
	var foe := StrongestFoe.of(StrongestFoe.fair(near, pts[-1]))
	return StarGatherFx.spawn(ctx, s, pts, foe, roundi(s.damage * s.gather_ratio * boss_k(s, foe))) if foe else null
