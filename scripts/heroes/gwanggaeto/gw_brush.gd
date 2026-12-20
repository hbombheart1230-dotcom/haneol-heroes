class_name GwBrush
extends RefCounted
## 광개토 효과 사임당식 (12-20 사용자 '응'): 광개토 기술이 긋던 꺾인 줄(add_bolt)·곧은 줄(add_slash)·한 번에 펼치던 띠를
## 사임당 붓획으로 (GwBrushData): 0.24초 칠함 곡선에 그어지며 붓끝 머리가 달리고, 치는 순간이 가장 굵고 진하며,
## 꼬리부터 마름. 먹 → 색 → 빛 차례. 판정·피해·박자는 각 기술 그대로 (그림만). 순신 YiSwingStroke와 같은 틀.


static func on() -> bool:
	return GwBrushData.get_default().swing != null


## 붓획 하나: a(꼬리) → b(머리). hit_in = 치는 순간까지 남은 초 — 그만큼 앞서 칠하기 시작해 치는 순간이 정점
## (없으면 지금부터 그어져 draw초 뒤 정점). ink: 밑 먹 윤곽을 먼저 깐다.
## v: 색을 줄 기술 그림 (광개토 색 차례 ramp; 비면 기본 먹빛).
static func stroke(ctx: SkillContext, tex: Texture2D, a: Vector2, b: Vector2, w: float, bright := 1.0, hit_in := 0.0,
		ink := true, v: SkillVfxData = null) -> void:
	var g := GwBrushData.get_default()
	var sw := g.swing
	if sw == null or tex == null or a.distance_squared_to(b) < 1.0:
		return
	var start := hit_in - minf(sw.peak_t(), maxf(hit_in, 0.0))
	if ink and g.ink.a > 0.0:
		later(ctx, start - g.ink_lead, func() -> void:
			Feedback.vfx_ink_strip(tex, a, b, w * g.ink_k, g.ink, sw.life(), sw.draw))
	var col := tint(v)
	later(ctx, start, func() -> void:
		if Feedback.instance and Feedback.instance.decals:
			Feedback.instance.decals.swing(tex, a, b, w, bright, sw, col))


## 번개 붓획 (꺾인 줄 add_bolt 대신): 폭은 예전 줄 폭 × bolt_w_k. 반환: 그었는지.
static func bolt(ctx: SkillContext, a: Vector2, b: Vector2, w: float, bright := 1.0, hit_in := 0.0,
		v: SkillVfxData = null) -> bool:
	var g := GwBrushData.get_default()
	if not on() or g.bolt_tex == null:
		return false
	stroke(ctx, g.bolt_tex, a, b, w * g.bolt_w_k, bright * g.bolt_bright, hit_in, true, null if g.bolt_baked else v)
	return true


## 하늘 벼락 (v.bolt_height 위 → at): 기술 그림 값(bolt_width·bolt_height)으로. 반환: 그었는지.
static func sky(ctx: SkillContext, v: SkillVfxData, at: Vector2, k := 1.0, hit_in := 0.0) -> bool:
	if v == null or not v.has_bolt():
		return false
	return bolt(ctx, at + Vector2(0, -v.bolt_height), at, v.bolt_width * k, 1.0, hit_in, v)


## 쾅 자리 하늘 벼락 (예전 SkillContext.impact의 꺾인 줄): 기술의 sky_from 단계부터. 반환: 그었는지.
static func impact_sky(ctx: SkillContext, skill: SkillDef, at: Vector2, k := 1.0, hit_in := 0.0) -> bool:
	var g := GwBrushData.get_default()
	if skill == null or not g.sky_from.has(String(skill.id)) or not GrowthStep.on(int(g.sky_from[String(skill.id)]), skill.vfx_level):
		return false
	return sky(ctx, skill.vfx_impact, at, k, hit_in)


## 벽력돌파 길 그림 (ThunderTrailSkill.cast): 쾅이 hit_in초 뒤 — 길 띠(먹 윤곽 → 색 → 빛)·붓 번개·길 끝 하늘 벼락·띠 빛 벼락이
## 그때 정점이 되게 미리 긋는다. 그림 종류·자리·폭은 예전 thunder와 같다. 반환: 그은 획 수 (시험).
static func thunder_path(ctx: SkillContext, s: ThunderTrailSkill, a: Vector2, b: Vector2, hit_in: float) -> int:
	var v := s.vfx_impact
	var n := 0
	if v and (v.strip or v.strip_sheet):
		var w := s.width + 2.0 * s.strip_edge_px
		if v.strip_light:
			w *= v.strip_light.band_k(s.vfx_level)
		stroke(ctx, v.strip_at(0.0), a, b, w, v.bright_for(s.vfx_level), hit_in, true, v)
		n += 1
	if s.line_tex:
		stroke(ctx, s.line_tex, a, b, s.line_width, 1.3, hit_in, false, v)
		n += 1
	if bolt(ctx, a, b, s.width * 0.5, 1.0, hit_in, v):
		n += 1
	if impact_sky(ctx, s, b, 1.0, hit_in):  # 길 끝 쾅 하늘 벼락 (ctx.impact의 꺾인 줄 대신)
		n += 1
	return n + s.light_bolts(ctx, a, b, hit_in)


## 곧은 먹 획 (add_slash 대신). 반환: 그었는지.
static func line(ctx: SkillContext, a: Vector2, b: Vector2, w: float, bright := 1.0, hit_in := 0.0,
		v: SkillVfxData = null) -> bool:
	var g := GwBrushData.get_default()
	if not on() or g.line_tex == null:
		return false
	stroke(ctx, g.line_tex, a, b, w, bright, hit_in, false, v)
	return true


## 노드 그림(땅 갈라짐·금)이 draw초 동안 칠함 곡선(1-(1-k)²)으로 grow배 부푼다 (가운데 기준).
## fitted: 판정 끝에 맞춘 그림이면 1/grow → 1 (다 부푼 끝 = 판정 끝, 닿는 거리를 속이지 않게), 아니면 1 → grow. 반환: 받은 노드.
static func swell(n: Node2D, fitted := true) -> Node2D:
	var g := GwBrushData.get_default()
	if n == null or not on() or g.grow <= 1.0 or not n.is_inside_tree():
		return n
	var to := Vector2.ONE if fitted else Vector2.ONE * g.grow
	n.scale = to / g.grow
	var tw := n.create_tween()
	tw.tween_property(n, "scale", to, g.draw).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return n


## 그림이 치는 순간 정점이 되려면 지금부터 몇 초 뒤 칠하기 시작하는가 (hit_in초 뒤 침).
static func lead(hit_in: float) -> float:
	var sw := GwBrushData.get_default().swing
	return maxf(hit_in - (sw.peak_t() if sw else 0.0), 0.0)


static var _tints: Dictionary = {}


## 붓 띠 색만 주는 사본 (띠 빛 번짐 strip_light·띠 그림 없이): 빛 번짐이 칠하는 동안 먼저 넓게 퍼지면 먹 → 색 → 빛 차례가 깨진다.
## 빛은 띠 정점 밝기(swing.ink_peak)만. 같은 그림이면 사본 하나.
static func tint(v: SkillVfxData) -> SkillVfxData:
	if v == null or (v.strip_light == null and v.strip_sheet == null):
		return v
	var id := v.get_instance_id()
	if not _tints.has(id):
		var c := v.duplicate() as SkillVfxData
		c.strip_light = null
		c.strip_sheet = null
		_tints[id] = c
	return _tints[id]


static func later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	if delay <= 0.0:
		fn.call()
	elif ctx and is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, delay, fn)
