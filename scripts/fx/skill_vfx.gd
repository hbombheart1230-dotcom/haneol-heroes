class_name SkillVfx
extends Node2D
## 기술 이펙트 입자 (물방울·불똥·별·글자·먹·꽃잎). KillFx처럼 노드 하나의 _draw로 모두 그린다.
## 모양은 SkillVfxData, 개수 상한·수묵 셰이더 세기는 CombatFeelData("기술 이펙트").

const SHADER := preload("res://shaders/ink_vfx.gdshader")
## 글자 입자 그림 (구운 자모). 비면 예전처럼 draw_string.
const GLYPH_STRIP_PATH := "res://data/vfx/glyph_strip.tres"
static var _strip: GlyphStripData

var feel: CombatFeelData
## {data, pos, vel, t, life, size, rot, spin, glyph}
var _parts: Array[Dictionary] = []
var _glyph_i: int = 0
var _accent_i: int = 0  # SkillVfxData.accent_every 셈 (모든 터짐에 걸쳐)


func _init(p_feel: CombatFeelData = null) -> void:
	feel = p_feel if p_feel else CombatFeelData.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var noise := NoiseTexture2D.new()
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	mat.set_shader_parameter("noise_tex", noise)
	mat.set_shader_parameter("roughness", feel.vfx_roughness)
	mat.set_shader_parameter("edge_ink", feel.vfx_edge_ink)
	mat.set_shader_parameter("noise_scale", feel.vfx_noise_scale)
	material = mat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 구운 글자 칸(밉맵)을 1/2~1/4로 줄여 그려도 매끈 (밉맵 없는 그림은 그대로)


func count() -> int:
	return _parts.size()


## 터뜨리기. dir은 FORWARD일 때 방향 (없으면 위). level = 기술 강화 단계 (입자 수·크기가 늘어난다).
func burst(data: SkillVfxData, pos: Vector2, dir: Vector2 = Vector2.ZERO, level: int = 0) -> void:
	if data == null or data.count <= 0:
		return
	var size_k := data.size_mult(level)
	var base := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.UP
	if data.aim == SkillVfxData.Aim.UP:
		base = Vector2.UP
	var half := deg_to_rad(data.spread_deg) * 0.5
	for i in data.count_for(level):
		var a := VfxRng.f() * TAU if data.aim == SkillVfxData.Aim.RADIAL else base.angle() + VfxRng.range_f(-half, half)
		var v := Vector2.from_angle(a) * VfxRng.range_f(data.speed.x, data.speed.y)
		var glyph := ""
		if data.shape == SkillVfxData.Shape.GLYPH and data.glyphs != "":
			glyph = data.glyphs[_glyph_i % data.glyphs.length()]
			_glyph_i += 1
		var acc := false
		if data.accent_every > 0:
			acc = _accent_i % data.accent_every == 0
			_accent_i += 1
		_parts.append({"data": data, "pos": pos + Vector2.from_angle(VfxRng.f() * TAU) * VfxRng.f() * data.spawn_radius,
			"vel": v, "t": 0.0, "life": VfxRng.range_f(data.life.x, data.life.y),
			"size": VfxRng.range_f(data.size.x, data.size.y) * size_k, "rot": VfxRng.f() * TAU,
			"spin": VfxRng.range_f(-data.spin, data.spin), "glyph": glyph, "acc": acc,
			"tex": data.part_art[i % data.part_art.size()] if not data.part_art.is_empty() else null})
	while _parts.size() > maxi(feel.max_vfx_particles, 0):
		_parts.pop_front()


func _process(delta: float) -> void:
	# 그릴 것이 없으면 다시 그리지 않는다 (비운 뒤 한 번만 지움, FxLayer와 같이) — 2026-12-03 한가한 틀 측정
	var was := _shown
	step(delta)
	_shown = not _parts.is_empty()
	if _shown or was:
		queue_redraw()


var _shown := false


## 시간 진행 (테스트에서 직접 부른다). 제자리에서 지운다.
func step(delta: float) -> void:
	var i := _parts.size() - 1
	while i >= 0:
		var p := _parts[i]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= float(p["life"]):
			_parts.remove_at(i)
		else:
			var d: SkillVfxData = p["data"]
			var v: Vector2 = p["vel"]
			v = v * maxf(1.0 - d.damping * delta, 0.0) + Vector2(0, d.gravity * delta)
			p["vel"] = v
			p["pos"] = (p["pos"] as Vector2) + v * delta
			p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
		i -= 1


func _draw() -> void:
	var lift := VfxTextures.parts()  # 붓 밝기 표·모양 그림은 그리기마다 한 번 (조각마다 부르던 것)
	var brushes: Dictionary = {}
	var clear := BossClearView.bodies(self)  # 우두머리 몸을 덮은 조각은 옅게 (BossClearView, 우두머리 싸움에만)
	for p in _parts:
		var d: SkillVfxData = p["data"]
		var k := float(p["t"]) / float(p["life"])
		var s := float(p["size"]) * lerpf(1.0, d.size_end, k)
		var col := d.color.lerp(d.color_end, k)
		if p.get("acc", false):
			col = d.accent_color.lerp(Color(d.accent_color, 0.0), k)
		if not clear.is_empty():
			col.a *= BossClearView.body_alpha(p["pos"], s, float(p["t"]), clear, BossInk.data())
		var rot := float(p["rot"])
		if d.shape == SkillVfxData.Shape.GLYPH:  # 글자는 똑바로 시작해 천천히 돈다
			rot = float(p["spin"]) * float(p["t"])
		var scale := Vector2.ONE
		if d.align_to_velocity:
			rot = (p["vel"] as Vector2).angle()
			scale = Vector2(d.stretch, 1.0)
		draw_set_transform(p["pos"], rot, scale)
		if d.shape == SkillVfxData.Shape.GLYPH and p["glyph"] != "":
			var st := strip()
			var reg := st.region(p["glyph"]) if st else Rect2()
			if reg.size.x > 0.0:  # 구운 글자 칸 (같은 글꼴·자리, 한 장이라 묶임)
				var c := s * st.cell_k
				draw_texture_rect_region(st.tex, Rect2(-c * 0.5, -c * 0.5, c, c), reg, col)
			else:
				var fs := int(maxf(s, 8.0))
				draw_string(UiStyle.TITLE_FONT, Vector2(-s * 0.5, s * 0.35), p["glyph"], HORIZONTAL_ALIGNMENT_LEFT,
					-1, fs, col)
		elif p["tex"] != null:  # 부품 그림 조각 (색은 그림 그대로 투명도만 따라감, part_tint면 color로 물들임)
			var tex: Texture2D = p["tex"]
			var h := s * tex.get_height() / maxf(tex.get_width(), 1.0)
			draw_texture_rect(tex, Rect2(-s * 0.5, -h * 0.5, s, h), false, col if d.part_tint else Color(1, 1, 1, col.a))
		else:  # 붓 그림 조각을 color로 물들여 (코드 도형 대신, VfxBrushParts)
			var bt: Texture2D = brushes.get(d.shape)
			if bt == null:
				bt = VfxTextures.brush(d.shape)
				brushes[d.shape] = bt
			var bh := s * bt.get_height() / maxf(bt.get_width(), 1.0)
			draw_texture_rect(bt, Rect2(-s * 0.5, -bh * 0.5, s, bh), false, lift.lifted(col) if lift else col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓 입자 밝기 올림 (VfxBrushParts.lift; 표가 없으면 그대로).
static func _lift(col: Color) -> Color:
	var p := VfxTextures.parts()
	return p.lifted(col) if p else col


static func strip() -> GlyphStripData:
	if _strip == null and ResourceLoader.exists(GLYPH_STRIP_PATH):
		_strip = load(GLYPH_STRIP_PATH) as GlyphStripData
	return _strip
