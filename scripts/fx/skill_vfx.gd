class_name SkillVfx
extends Node2D
## 기술 이펙트 입자 (물방울·불똥·별·글자·먹·꽃잎). KillFx처럼 노드 하나의 _draw로 모두 그린다.
## 모양은 SkillVfxData, 개수 상한·수묵 셰이더 세기는 CombatFeelData("기술 이펙트").

const SHADER := preload("res://shaders/ink_vfx.gdshader")

var feel: CombatFeelData
## {data, pos, vel, t, life, size, rot, spin, glyph}
var _parts: Array[Dictionary] = []
var _glyph_i: int = 0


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
		_parts.append({"data": data, "pos": pos + Vector2.from_angle(VfxRng.f() * TAU) * VfxRng.f() * data.spawn_radius,
			"vel": v, "t": 0.0, "life": VfxRng.range_f(data.life.x, data.life.y),
			"size": VfxRng.range_f(data.size.x, data.size.y) * size_k, "rot": VfxRng.f() * TAU,
			"spin": VfxRng.range_f(-data.spin, data.spin), "glyph": glyph,
			"tex": data.part_art[i % data.part_art.size()] if not data.part_art.is_empty() else null})
	while _parts.size() > maxi(feel.max_vfx_particles, 0):
		_parts.pop_front()


func _process(delta: float) -> void:
	step(delta)
	queue_redraw()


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


## 그리는 차례: 모양(붓 그림)마다 한 번씩 돌아 같은 그림끼리 붙여 그린다 — 점·별·불똥이 섞여 번갈면 그림이 바뀔 때마다
## 그리기 호출 (성좌진 +4, 2026-12-03 cover_probe). 입자끼리 겹 차례는 의미가 없다. 부품 그림(part_art)은 마지막에 만든 차례로.
const _PASSES := [SkillVfxData.Shape.DOT, SkillVfxData.Shape.SPLAT, SkillVfxData.Shape.SHARD, SkillVfxData.Shape.PETAL,
	SkillVfxData.Shape.STAR, SkillVfxData.Shape.GLYPH, -1]


func _draw() -> void:
	for pass_shape in _PASSES:
		_draw_pass(pass_shape)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_pass(pass_shape: int) -> void:
	for p in _parts:
		var d: SkillVfxData = p["data"]
		if (pass_shape == -1) != (p["tex"] != null) or (pass_shape != -1 and d.shape != pass_shape):
			continue
		var k := float(p["t"]) / float(p["life"])
		var s := float(p["size"]) * lerpf(1.0, d.size_end, k)
		var col := d.color.lerp(d.color_end, k)
		var rot := float(p["rot"])
		if d.shape == SkillVfxData.Shape.GLYPH:  # 글자는 똑바로 시작해 천천히 돈다
			rot = float(p["spin"]) * float(p["t"])
		var scale := Vector2.ONE
		if d.align_to_velocity:
			rot = (p["vel"] as Vector2).angle()
			scale = Vector2(d.stretch, 1.0)
		draw_set_transform(p["pos"], rot, scale)
		if d.shape == SkillVfxData.Shape.GLYPH and p["glyph"] != "":
			var fs := int(maxf(s, 8.0))
			draw_string(UiStyle.TITLE_FONT, Vector2(-s * 0.5, s * 0.35), p["glyph"], HORIZONTAL_ALIGNMENT_LEFT,
				-1, fs, col)
		elif p["tex"] != null:  # 부품 그림 조각 (색은 그림 그대로 투명도만 따라감, part_tint면 color로 물들임)
			var tex: Texture2D = p["tex"]
			var h := s * tex.get_height() / maxf(tex.get_width(), 1.0)
			draw_texture_rect(tex, Rect2(-s * 0.5, -h * 0.5, s, h), false, col if d.part_tint else Color(1, 1, 1, col.a))
		else:  # 붓 그림 조각을 color로 물들여 (코드 도형 대신, VfxBrushParts)
			var bt := VfxTextures.brush(d.shape)
			var bh := s * bt.get_height() / maxf(bt.get_width(), 1.0)
			draw_texture_rect(bt, Rect2(-s * 0.5, -bh * 0.5, s, bh), false, _lift(col))


## 붓 입자 밝기 올림 (VfxBrushParts.lift; 표가 없으면 그대로).
static func _lift(col: Color) -> Color:
	var p := VfxTextures.parts()
	return p.lifted(col) if p else col
