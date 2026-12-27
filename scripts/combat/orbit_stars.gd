class_name OrbitStars
extends OrbitGlyphs
## 영웅 둘레를 도는 작은 별 (세종 별 갈래 간판 '유성 · 떠도는 별', 메인 12-16). 판정·박자는 OrbitGlyphs 그대로
## (별 수 = glyphs 글자 수, 그리지는 않음), 그림만 붓 별 그림 하나를 별마다 (같은 그림 = 그리기 한 번에 묶임).

var star_art: Texture2D
var star_px: float = 56.0
## 별 뒤로 끌리는 붓 꼬리 (라디안, 0이면 없음)와 굵기(px).
var tail: float = 0.0
var tail_px: float = 32.0
var tail_from: float = 0.05  # 획의 머리는 별 그림 바로 뒤에 붙는다 (라디안, tail은 별부터 끝까지)
var tail_faint: float = 0.85  # 오래 켜져 있는 그림: 영웅과 적 예고를 가리지 않게 옅게
var _tails: MeshInstance2D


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


func _ready() -> void:
	super()
	if star_art and tail > 0.0:
		_make_tails(glyphs.length())


func _draw() -> void:
	if star_art == null:
		return
	var fade := clampf((duration - age()) / 0.4, 0.0, 1.0) * clampf(age() / 0.2, 0.0, 1.0)
	var n := glyphs.length()
	var s := Vector2.ONE * star_px
	if _tails:
		_tails.rotation = _glyph_angle(0, n)
		(_tails.material as ShaderMaterial).set_shader_parameter("faint", tail_faint * fade)
	for i in n:
		draw_texture_rect(star_art, Rect2(_glyph_at(i, n) - s * 0.5, s), false, Color(1, 1, 1, fade))


## 붓 획을 도는 길을 따라 휘어 별마다 뒤에 붙인다 (33: 별에서 가장 굵고 털마다 다른 길이로 빠지는 획. 붓 그림은 배가 불러 노란 잎으로 보였다). 별이 몇이든 그물 하나, 그리기 한 번. 도는 것은 그물을 돌린다.
func _make_tails(n: int) -> void:
	const SEG := 12
	var ways: Array[PackedVector2Array] = []
	for q in n:
		var way := PackedVector2Array()
		for k in SEG + 1:  # 꼬리 끝 → 별
			way.append(Vector2.from_angle(TAU * q / n - signf(spin_speed) * lerpf(tail, tail_from, float(k) / SEG)) * radius)
		ways.append(way)
	_tails = MeshInstance2D.new()
	_tails.mesh = SjBrushMesh.ribbons(ways)
	_tails.material = SjBrushMesh.material({"kind": 1, "fly": 1.0, "age": 1.0, "tail": 1.0, "thick": tail_px * 0.5, "heat": 0.3, "hairs": 5.0, "faint": 0.0})
	_tails.show_behind_parent = true  # 별이 꼬리 앞에
	add_child(_tails)
