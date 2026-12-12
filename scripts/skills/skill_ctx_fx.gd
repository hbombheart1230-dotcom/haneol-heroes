class_name SkillCtxFx
extends RefCounted
## SkillContext 그림 도우미 (skill_context.gd에서 나눔, 300줄 검토 — 동작 같음): 판정 끝 작은 그림, 덧색 잔번개, 번개 진하기.


## 판정 끝 그림이 화면 상한에 막혀 작으면 판정 둘레에 작은 그림을 찍는다 (SkillVfxData.edge_mark_vfx).
static func edge_marks(ctx: SkillContext, v: SkillVfxData, pos: Vector2, reach: float) -> void:
	if v.edge_mark_vfx == null or reach <= 0.0 or Feedback.instance == null or Feedback.instance.decals == null:
		return
	var dec := Feedback.instance.decals
	var pl := FxCoverage.plan(v, ctx.skill.vfx_level, reach, dec.pieces.stage, FxCoverage.view_width(dec))
	if float(pl["size"]) * v.art_fill * 0.5 >= reach * 0.97:
		return  # 그림이 판정 끝까지 닿는다
	var n := maxi(ceili(TAU * reach / maxf(v.edge_mark_spacing, 10.0)), 6)
	for i in n:
		var d := Vector2.from_angle(TAU * i / n)
		Feedback.vfx_burst(v.edge_mark_vfx, pos + d * reach, d, ctx.skill.vfx_level)


## 덧색 잔번개 (SkillVfxData.accent_every > 0): 번개 가운데서 갈라져 끝으로 가는 가는 줄 하나 (굵기 0.22배·길이 30%, 면적 ≈ 6%; 12-09 Codex '푸른 호 짧게').
## 광개토 금빛 번개 사이 푸른 잔번개 (사용자 12-09 '푸른 번개는 아주 포인트만').
static func accent_arc(ctx: SkillContext, v: SkillVfxData, a: Vector2, b: Vector2, width: float, duration: float) -> void:
	if v.accent_every <= 0 or ctx.fx == null:
		return
	var side := (b - a).orthogonal().normalized() * v.bolt_jitter * 0.6 * VfxRng.range_f(-1.0, 1.0)
	ctx.fx.add_bolt(a.lerp(b, v.accent_arc_from) + side, b, maxf(width * v.accent_arc_width, 2.0), duration * v.accent_arc_time, v.accent_color,
		maxi(v.bolt_segments / 3, 2), v.bolt_jitter * 0.8, bolt_alpha(ctx, v))


## 번개 줄기 진하기: 기술 모습 단계 모양(SkillStageLook.bolt_alpha)이 그 단계에서 흐리게 하면 낮춘다 (보통 1).
static func bolt_alpha(ctx: SkillContext, v: SkillVfxData) -> float:
	if v.stage_look == null or ctx.skill == null:
		return 1.0
	return v.stage_look.bolt_alpha_at(SkillGrowthData.get_default().stage_of(ctx.skill.vfx_level))
