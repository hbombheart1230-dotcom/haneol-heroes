class_name OrbitStars
extends OrbitGlyphs
## 영웅 둘레를 도는 작은 별 (세종 별 갈래 간판 '유성 · 떠도는 별', 메인 12-16). 판정·박자는 OrbitGlyphs 그대로
## (별 수 = glyphs 글자 수, 그리지는 않음), 그림만 붓 별 그림 하나를 별마다 (같은 그림 = 그리기 한 번에 묶임).

var star_art: Texture2D
var star_px: float = 56.0
## 별 뒤로 끌리는 붓 꼬리 (라디안, 0이면 없음)와 굵기(px).
var tail: float = 0.0
var tail_px: float = 88.0
var tail_color := Color(1.0, 0.82, 0.4, 1.0)
var tail_ink := Color(0.08, 0.06, 0.05, 0.75)  # 밑 먹 그림자 (별 터짐 빛살과 같은 붓 결)


## n개 별 고리 (glyphs는 수만 센다: 글자로 그리지 않는다).
static func make(p_ctx: SkillContext, n: int, r: float, life: float, dmg: int, interval: float, art: Texture2D, px: float) -> OrbitStars:
	var o := OrbitStars.new()
	o.ctx = p_ctx
	o.owner_node = p_ctx.player
	o.follow = p_ctx.player
	o.glyphs = "별".repeat(maxi(n, 1))
	o.radius = r
	o.duration = life
	o.damage = dmg
	o.hit_interval = interval
	o.spin_speed = 2.6
	o.glyph_radius = px * 0.5
	o.hit_core = false
	o.star_art = art
	o.star_px = px
	o.over_z = 5  # 적 위 (FxLayer와 같음)
	return o


func _draw() -> void:
	if star_art == null:
		return
	var fade := clampf((duration - age()) / 0.4, 0.0, 1.0) * clampf(age() / 0.2, 0.0, 1.0)
	var n := glyphs.length()
	var s := Vector2.ONE * star_px
	if tail > 0.0:
		_draw_tails(n, fade)
	for i in n:
		draw_texture_rect(star_art, Rect2(_glyph_at(i, n) - s * 0.5, s), false, Color(1, 1, 1, fade))


## 붓 획을 도는 길을 따라 휘어 별마다 뒤에 붙인다: 별 쪽이 굵고 꼬리 끝은 가늘고 옅다. 별이 몇이든 그리기 한 번.
func _draw_tails(n: int, fade: float) -> void:
	var stroke: Texture2D = Feedback.feel_data().stroke_art
	if stroke == null:
		return
	const SEG := 8
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for q in n * 2:  # 먹 그림자를 모두, 그다음 빛
		var ink := q < n
		var head := _glyph_angle(q % n, n)
		for k in SEG + 1:
			var f := float(k) / SEG
			var d := Vector2.from_angle(head - signf(spin_speed) * tail * f)
			var w := tail_px * 0.5 * (1.0 - f) * (1.35 if ink else 1.0)
			var base := tail_ink if ink else tail_color
			var c := Color(base, base.a * fade * (1.0 - f * f))
			var at := pts.size()
			pts.append_array([d * (radius - w), d * (radius + w)])
			cols.append_array([c, c])
			uvs.append_array([Vector2(f, 0), Vector2(f, 1)])
			if k < SEG:
				idx.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), stroke.get_rid())
