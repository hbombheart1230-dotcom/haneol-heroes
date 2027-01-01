class_name DeathFx
extends Node2D
## 속성별 처치 모습 (DeathStyleData): 물 = 번지며 씻겨 내려가는 물 얼룩·물 조각·젖은 자국, 번개 = 번쩍 → 재·먼지·금 간 자국,
## 글자 = 자모 획과 금빛 별이 떠오름, 먹 = 먹 방울(KillFx)과 꽃잎. 조각·자국은 칸을 미리 잡아 돌려 쓰고 (상한 max_bits·max_marks)
## 프레임마다 배열을 만들지 않는다.

enum Bit { TEX, GLYPH, BLOB, FLASH }
## 글자 조각 크기 범위 (px, 처치 배율 size_k 곱하기 전).
const GLYPH_PX := Vector2(30.0, 44.0)

var data: DeathStyleData
## 조각
var _b_kind := PackedInt32Array()
var _b_pos := PackedVector2Array()
var _b_vel := PackedVector2Array()
var _b_t := PackedFloat32Array()
var _b_life := PackedFloat32Array()
var _b_size := PackedFloat32Array()
var _b_rot := PackedFloat32Array()
var _b_spin := PackedFloat32Array()
var _b_grav := PackedFloat32Array()
var _b_color := PackedColorArray()
var _b_glyph := PackedStringArray()
var _b_tex: Array[Texture2D] = []
var _b_next: int = 0
## 바닥 자국 (물 얼룩·젖은 자국·금 간 자국)
var _m_pos := PackedVector2Array()
var _m_t := PackedFloat32Array()
var _m_life := PackedFloat32Array()
var _m_size := PackedFloat32Array()
var _m_grow := PackedFloat32Array()
var _m_slide := PackedFloat32Array()
var _m_rot := PackedFloat32Array()
var _m_color := PackedColorArray()
var _m_tex: Array[Texture2D] = []
var _m_next: int = 0
## 더하기 빛 층 (번쩍 덩이·심, 불똥).
var _light: Node2D
var _light_batches: Dictionary = {}  # Texture2D → InkBatch


func _init(p_data: DeathStyleData = null) -> void:
	data = p_data if p_data else DeathStyleData.new()
	var n := maxi(data.max_bits, 1)
	_b_kind.resize(n)
	_b_pos.resize(n)
	_b_vel.resize(n)
	_b_t.resize(n)
	_b_life.resize(n)
	_b_size.resize(n)
	_b_rot.resize(n)
	_b_spin.resize(n)
	_b_grav.resize(n)
	_b_color.resize(n)
	_b_glyph.resize(n)
	_b_tex.resize(n)
	for i in n:
		_b_t[i] = -1.0
	var m := maxi(data.max_marks, 1)
	_m_pos.resize(m)
	_m_t.resize(m)
	_m_life.resize(m)
	_m_size.resize(m)
	_m_grow.resize(m)
	_m_slide.resize(m)
	_m_rot.resize(m)
	_m_color.resize(m)
	_m_tex.resize(m)
	for i in m:
		_m_t[i] = -1.0
	_light = Node2D.new()  # 번쩍·불똥은 더하기 빛 (보통 섞기면 흰 종이 조각처럼 보였다, 12-17)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = mat
	_light.draw.connect(_draw_light)
	add_child(_light)


func bit_count() -> int:
	var n := 0
	for t in _b_t:
		if t >= 0.0:
			n += 1
	return n


func mark_count() -> int:
	var n := 0
	for t in _m_t:
		if t >= 0.0:
			n += 1
	return n


## 처치 한 번: pos = 쓰러진 몸, element = water·thunder·glyph·ink, big = 큰 처치.
func burst(pos: Vector2, element: StringName, big: bool) -> void:
	var d := data
	var k := d.size_k(big)
	var tk := d.time_k(big)
	match element:
		&"water":
			_mark(pos, d.water_stain, d.water_bloom * k, 0.6, d.water_slide * k, d.water_bloom_time * tk, Color(d.water_color, 0.75))
			_mark(pos, d.water_stain, d.water_bloom * 0.9 * k, 0.15, 0.0, d.water_stain_time * tk, Color(d.water_color.darkened(0.5), 0.35))
			for i in d.count(d.water_bits, big):
				var v := Vector2.from_angle(VfxRng.range_f(-PI * 0.95, -PI * 0.05)) * VfxRng.range_f(120.0, 280.0) * k
				_bit(Bit.TEX, pos + Vector2(0, -24), v, VfxRng.range_f(0.35, 0.55) * tk, VfxRng.range_f(28.0, 48.0) * k,
					700.0, Color.WHITE, _pick(d.water_parts), "")
		&"thunder":
			if _count_kind(Bit.FLASH) < d.flash_max:  # 무리를 한꺼번에 잡으면 번쩍이 화면을 덮는다: 넘는 몫은 불똥·재만
				_bit(Bit.FLASH, pos + Vector2(0, -30), Vector2.ZERO, d.flash_time, d.flash_radius * k, 0.0, d.flash_color, null, "")
			_mark(pos, d.crack_art, d.crack_size * k, 0.1, 0.0, d.crack_time * tk, d.crack_color)
			if d.spark_art and d.spark_bits > 0:
				for i in d.count(d.spark_bits, big):
					var turn := VfxRng.range_f(-PI * 0.95, -PI * 0.05)
					_bit(Bit.TEX, pos + Vector2(0, -30), Vector2.from_angle(turn) * VfxRng.range_f(260.0, 420.0) * k,
						VfxRng.range_f(0.22, 0.32) * tk, VfxRng.range_f(54.0, 80.0) * k, 0.0, d.spark_color, d.spark_art, "")
					var sp := posmod(_b_next - 1, _b_t.size())
					_b_rot[sp] = turn  # 튀는 쪽으로 누운 획 (돌지 않음)
					_b_spin[sp] = 0.0
			for i in d.count(d.ash_bits, big):
				var v := Vector2(VfxRng.range_f(-70.0, 70.0), VfxRng.range_f(-150.0, -40.0)) * k
				_bit(Bit.TEX, pos + Vector2(VfxRng.range_f(-18.0, 18.0), VfxRng.range_f(-50.0, -10.0)), v,
					VfxRng.range_f(0.55, 0.85) * tk, VfxRng.range_f(16.0, 28.0) * k, 90.0, d.ash_color, _pick(d.ash_parts), "")
		&"glyph":
			var room := maxi(d.max_glyph_bits - _count_kind(Bit.GLYPH), 0)  # 글자 조각은 글꼴이라 묶이지 않는다: 상한
			for i in d.count(d.glyph_bits, big):
				var v := Vector2(VfxRng.range_f(-60.0, 60.0), VfxRng.range_f(-150.0, -70.0)) * k
				var at := pos + Vector2(VfxRng.range_f(-20.0, 20.0), VfxRng.range_f(-60.0, -20.0))
				if i >= room:  # 넘치면 금빛 별 (그림이라 한 번에 그린다)
					_bit(Bit.TEX, at, v, VfxRng.range_f(0.4, 0.6) * tk, VfxRng.range_f(22.0, 32.0) * k, 0.0, Color.WHITE, d.star_art, "")
					continue
				var g := d.glyphs[VfxRng.i() % maxi(d.glyphs.length(), 1)] if d.glyphs != "" else "ㅇ"
				_bit(Bit.GLYPH, at, v, VfxRng.range_f(0.6, 0.9) * tk, VfxRng.range_f(GLYPH_PX.x, GLYPH_PX.y) * k, -40.0, d.glyph_color, null, g)
			for i in d.count(d.star_bits, big):
				var v := Vector2.from_angle(VfxRng.f() * TAU) * VfxRng.range_f(40.0, 120.0) * k + Vector2(0, -60.0)
				_bit(Bit.TEX, pos + Vector2(0, -36), v, VfxRng.range_f(0.4, 0.6) * tk, VfxRng.range_f(28.0, 42.0) * k,
					0.0, Color.WHITE, d.star_art, "")
		&"ink":
			var petal := d.petal_art if d.petal_art else VfxTextures.get_texture(SkillVfxData.Shape.PETAL)
			for i in d.count(d.petal_bits, big):
				var v := Vector2.from_angle(TAU * (i + VfxRng.f() * 0.6) / d.count(d.petal_bits, big)) * VfxRng.range_f(180.0, 300.0) * k 					+ Vector2(0, -120.0)  # 사방으로 흩날린 뒤 천천히 떨어진다
				_bit(Bit.TEX, pos + Vector2(VfxRng.range_f(-12.0, 12.0), VfxRng.range_f(-44.0, -20.0)), v,
					VfxRng.range_f(0.7, 1.0) * tk, VfxRng.range_f(20.0, 30.0) * k, 160.0, d.petal_color, petal, "")
			var fb := Feedback.instance
			if fb and fb.kill_fx:
				fb.kill_fx.drops(pos, Vector2.UP, d.count(d.ink_drops, big))


func _count_kind(kind: Bit) -> int:
	var n := 0
	for i in _b_t.size():
		if _b_t[i] >= 0.0 and _b_kind[i] == kind:
			n += 1
	return n


static func _pick(list: Array[Texture2D]) -> Texture2D:
	return list[VfxRng.i() % list.size()] if not list.is_empty() else null


func _bit(kind: Bit, pos: Vector2, vel: Vector2, life: float, size: float, grav: float, color: Color,
		tex: Texture2D, glyph: String) -> void:
	if kind == Bit.TEX and tex == null:
		kind = Bit.BLOB
	var i := _b_next
	_b_next = (_b_next + 1) % _b_t.size()
	_rest = false
	_b_kind[i] = kind
	_b_pos[i] = pos
	_b_vel[i] = vel
	_b_t[i] = 0.0
	_b_life[i] = maxf(life, 0.01)
	_b_size[i] = size
	_b_rot[i] = VfxRng.f() * TAU
	_b_spin[i] = VfxRng.range_f(-6.0, 6.0)
	_b_grav[i] = grav
	_b_color[i] = color
	_b_tex[i] = tex
	_b_glyph[i] = glyph


func _mark(pos: Vector2, tex: Texture2D, size: float, grow: float, slide: float, life: float, color: Color) -> void:
	var i := _m_next
	_m_next = (_m_next + 1) % _m_t.size()
	_rest = false
	_m_pos[i] = pos
	_m_t[i] = 0.0
	_m_life[i] = maxf(life, 0.01)
	_m_size[i] = size
	_m_grow[i] = grow
	_m_slide[i] = slide
	_m_rot[i] = VfxRng.f() * TAU
	_m_color[i] = color
	_m_tex[i] = tex


func _process(delta: float) -> void:
	if _rest:
		return  # 살아 있는 칸이 없다: 빈 칸을 틀마다 훑지 않는다 (_bit·_mark가 깨운다)
	# 그릴 것이 없으면 다시 그리지 않는다 (비운 뒤 한 번만 지움, FxLayer와 같이) — 2026-12-03 한가한 틀 측정
	var was := _shown
	step(delta)
	_shown = _alive()
	if _shown or was:
		queue_redraw()
		_light.queue_redraw()
	_rest = not _shown


var _shown := false
var _rest := false


## 남은 조각·자국이 있나.
func _alive() -> bool:
	for v in _b_t:
		if v >= 0.0:
			return true
	for v in _m_t:
		if v >= 0.0:
			return true
	return false


func step(delta: float) -> void:
	for i in _b_t.size():
		if _b_t[i] < 0.0:
			continue
		_b_t[i] += delta
		if _b_t[i] >= _b_life[i]:
			_b_t[i] = -1.0
			_b_tex[i] = null
			continue
		_b_vel[i] = _b_vel[i] * maxf(1.0 - 2.5 * delta, 0.0) + Vector2(0, _b_grav[i]) * delta
		_b_pos[i] += _b_vel[i] * delta
		_b_rot[i] += _b_spin[i] * delta
	for i in _m_t.size():
		if _m_t[i] < 0.0:
			continue
		_m_t[i] += delta
		if _m_t[i] >= _m_life[i]:
			_m_t[i] = -1.0
			_m_tex[i] = null


## 그리기 호출 묶기 (2026-11-26 대형 16명을 한꺼번에 쓰러뜨리면 조각·자국마다 하나씩 144개): 그림 한 장마다 InkBatch 하나,
## 그림 없는 덩어리·먹 튐은 하나. 글자 조각(글꼴)만 따로. 모양·움직임은 그대로, 같은 층 안의 겹침 차례만 그림별로 모인다.
var _plain := InkBatch.new()
var _tex_batches: Dictionary = {}  # Texture2D → InkBatch
const _UV := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


## draw_set_transform(at, rot, scale) + draw_texture_rect(가운데 half 크기)와 같은 네 점을 그림별 묶음에.
func _quad(tex: Texture2D, at: Vector2, half: Vector2, rot: float, scale: Vector2, c: Color) -> void:
	if tex == null:
		return
	var b: InkBatch = _tex_batches.get(tex)
	if b == null:
		b = InkBatch.new()
		_tex_batches[tex] = b
	var pts := PackedVector2Array()
	for k in 4:
		var uv: Vector2 = _UV[k]
		var lp := Vector2((uv.x * 2.0 - 1.0) * half.x * scale.x, (uv.y * 2.0 - 1.0) * half.y * scale.y)
		pts.append(at + lp.rotated(rot))
	b.tex_quad(pts, PackedColorArray([c, c, c, c]), PackedVector2Array(_UV))


func _flush_textures() -> void:
	for tex: Texture2D in _tex_batches.keys():
		(_tex_batches[tex] as InkBatch).flush(self, tex)


func _draw() -> void:
	for i in _m_t.size():  # 바닥 자국 먼저 (세로로 눌러 바닥에 깐다)
		if _m_t[i] < 0.0:
			continue
		var k := _m_t[i] / _m_life[i]
		var s := _m_size[i] * (1.0 + _m_grow[i] * (1.0 - pow(1.0 - k, 2.0)))
		var c := _m_color[i]
		c.a *= 1.0 - k * k
		var at := _m_pos[i] + Vector2(0, _m_slide[i] * k)
		if _m_tex[i]:
			_quad(_m_tex[i], at, Vector2(s, s) * 0.5, 0.0, Vector2(1.0, 0.5), c)
		else:
			_plain.splash(at, s * 0.4, c, _m_rot[i])
	_plain.flush(self)
	_flush_textures()  # 자국이 조각 밑에
	var glyphs: Array[int] = []
	for i in _b_t.size():
		if _b_t[i] < 0.0:
			continue
		var k := _b_t[i] / _b_life[i]
		var c := _b_color[i]
		c.a *= 1.0 - k * k
		var s := _b_size[i]
		match _b_kind[i]:
			Bit.TEX:
				var tex := _b_tex[i]
				if _lit() and tex == data.spark_art:
					continue  # 불똥은 빛 층
				var h := s * tex.get_height() / maxf(tex.get_width(), 1.0)
				_quad(tex, _b_pos[i], Vector2(s, h) * 0.5, _b_rot[i], Vector2.ONE * (1.0 - 0.3 * k), c)
			Bit.GLYPH:
				glyphs.append(i)
			Bit.BLOB:
				_plain.blob(_b_pos[i], s * 0.35 * (1.0 - 0.4 * k), c, float(i), 0.18)  # 붓 먹 덩어리 (원 대신)
			Bit.FLASH:
				if not _lit():  # 예전: 보통 섞기 (그림이 없을 때)
					_flash_quads(i, k, c, s)
	_plain.flush(self)
	_flush_textures()
	for i in glyphs:  # 글자 조각 (글꼴)
		var k := _b_t[i] / _b_life[i]
		var c := _b_color[i]
		c.a *= 1.0 - k * k
		var s := _b_size[i]
		# 8px 단위 크기로 그리고 줄여 그림 (조각마다 크기가 달라 글꼴이 크기마다 글자판을 새로 만들었다 — S20 대마도 16~28ms, 끊김 12-05).
		# 테두리는 단위 크기 기준 굵기를 같이 줄이므로 전과 같은 s/9 굵기.
		SteppedText.text(self, UiStyle.TITLE_FONT, _b_pos[i] + Vector2(-s * 0.5, s * 0.35), _b_glyph[i], int(s), c, s,
			Color(0, 0, 0, 0.6 * c.a), _glyph_outline(SteppedText.base_px(int(s))))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 그림을 건 번쩍은 더하기 빛 층에서 (그림이 없는 예전 모습은 보통 층 그대로 — 시험·앞뒤 비교).
func _lit() -> bool:
	return data.flash_art != null


## 번쩍: 흰 심 + 몸에서 뻗는 짧은 번개 가지 (flash_forks, 불똥 그림을 눕혀 씀). 둥근 빛 덩이는 flash_glow 몫만 (0 = 없음, 12-24 '크림색 공이 몸을 덮음').
func _flash_quads(i: int, k: float, c: Color, s: float, lit: bool = false) -> void:
	var into := _light_batches if lit else _tex_batches
	var glow := data.flash_art if data.flash_art else VfxTextures.get_texture(SkillVfxData.Shape.DOT)
	var core := data.flash_core_art if data.flash_core_art else VfxTextures.get_texture(SkillVfxData.Shape.STAR)
	var forks := data.flash_forks if data.spark_art else 0
	var r := s * (0.8 + 0.7 * k) * (data.flash_glow if forks > 0 else 1.0)
	var rs := s * 0.9 * (1.0 - 0.5 * k)
	if r > 0.0:
		_quad_into(into, glow, _b_pos[i], Vector2(r, r), 0.0, Vector2(1.0, 1.25), Color(c, (0.5 if lit else 0.85) * c.a))
	_quad_into(into, core, _b_pos[i], Vector2(rs, rs), _b_rot[i], Vector2.ONE, Color(1, 1, 1, c.a))
	var ratio := (data.spark_art.get_height() / maxf(data.spark_art.get_width(), 1.0)) if forks > 0 else 0.0
	for j in forks:  # 가지마다 길이·쪽이 다르게 (조각 씨 = _b_rot, 틀마다 같다), 빠르게 뻗고 옅어짐
		var a := _b_rot[i] + TAU * float(j) / float(forks) + 0.5 * sin(_b_rot[i] * 7.0 + float(j) * 2.3)
		var ln := s * data.flash_fork_len * (0.75 + 0.35 * cos(_b_rot[i] * 5.0 + float(j) * 1.7)) * (0.55 + 0.45 * sqrt(k))
		var dir := Vector2.from_angle(a) * Vector2(1.0, 0.7)  # 바닥에 누운 쪽으로 살짝 눌러
		_quad_into(into, data.spark_art, _b_pos[i] + dir * ln * 0.5, Vector2(ln, ln * ratio) * 0.5, dir.angle(), Vector2.ONE, Color(data.spark_color, c.a))


## 빛 층 그리기: 번쩍과 불똥.
func _draw_light() -> void:
	if not _lit():
		return
	for i in _b_t.size():
		if _b_t[i] < 0.0:
			continue
		var k := _b_t[i] / _b_life[i]
		var c := _b_color[i]
		c.a *= 1.0 - k * k
		if _b_kind[i] == Bit.FLASH:
			_flash_quads(i, k, c, _b_size[i], true)
		elif _b_kind[i] == Bit.TEX and _b_tex[i] == data.spark_art:
			var tex := _b_tex[i]
			var h := _b_size[i] * tex.get_height() / maxf(tex.get_width(), 1.0)
			_quad_into(_light_batches, tex, _b_pos[i], Vector2(_b_size[i], h) * 0.5, _b_rot[i], Vector2.ONE, c)
	for tex: Texture2D in _light_batches.keys():
		(_light_batches[tex] as InkBatch).flush(_light, tex)


func _quad_into(into: Dictionary, tex: Texture2D, at: Vector2, half: Vector2, rot: float, scale: Vector2, c: Color) -> void:
	var keep := _tex_batches
	_tex_batches = into
	_quad(tex, at, half, rot, scale, c)
	_tex_batches = keep


## 글자 조각 테두리 굵기 (그리는 글꼴 크기 기준).
static func _glyph_outline(px: int) -> int:
	return maxi(roundi(px / 9.0), 2)


## 판 시작 예열(TextWarm)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: hero가 글자 조각으로 쓰러뜨리는 영웅(세종)이면
## 조각 글자 모두를 조각이 닿는 단위 크기마다 (보통·큰 처치 배율, _draw와 같은 글꼴·테두리).
static func warm_texts(hero: HeroData) -> Array:
	var d := DeathStyleData.get_default()
	var out: Array = []
	if hero == null or d == null or d.element_of(hero.id) != &"glyph" or d.glyphs == "":
		return out
	var seen := {}
	for big in [false, true]:
		var k := d.size_k(big)
		for px in range(int(GLYPH_PX.x * k), int(GLYPH_PX.y * k) + 1):
			var b := SteppedText.base_px(px)
			if not seen.has(b):
				seen[b] = true
				out.append([UiStyle.TITLE_FONT, d.glyphs, b, _glyph_outline(b)])
	return out
