class_name OrbitStars
extends OrbitGlyphs
## 영웅 둘레를 도는 작은 별 (세종 별 갈래 간판 '유성 · 떠도는 별', 메인 12-16). 판정·박자는 OrbitGlyphs 그대로
## (별 수 = glyphs 글자 수, 그리지는 않음), 그림만 붓 별 그림 하나를 별마다 (같은 그림 = 그리기 한 번에 묶임).

var star_art: Texture2D
var star_px: float = 56.0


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
	for i in n:
		draw_texture_rect(star_art, Rect2(_glyph_at(i, n) - s * 0.5, s), false, Color(1, 1, 1, fade))
