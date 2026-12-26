class_name GlyphRows
extends RefCounted
## 정음진 패의 보이는 글자 줄 (31, 메인 12-25 "완성이 0장보다 작은 글자가 더 많을 뿐이라 한눈에 안 다르다"): 그림만, 판정 점과 때는 그대로.
##  - 넓게: 바깥 줄이 장마다 큰 글자가 되고 수는 그만큼 준다 (판정 끝 안쪽에 선다).
##  - 많이: 한 줄이 칠 때마다 가운데에서 판정 고리까지 퍼지는 글자 물결이 된다.
##  - 작은 글자는 둘 중 하나라도 고르면 성기게. 줄 수(그리기)는 늘지 않는다.

const BIG := 0.55        ## 넓게 한 장마다 바깥 글자가 커지는 몫 (4장 3.2배)
const EDGE_IN := 32.0    ## 큰 글자 줄을 안으로 당기는 px (4장 기준): 글자 끝이 맞는 끝을 크게 넘지 않게
const THIN := 1.6        ## 작은 글자의 성긴 정도
const WAVE_SIZE := 1.3      ## 메인 12-26: 2배는 가운데에서 겹쳐 한 덩어리로 적을 덮었다
const WAVE_FROM := 0.65   ## 물결이 태어나는 자리 (판정 반지름의 몫)
const WAVE_OUT := Vector2(32, 53)  ## 많이만 골랐을 때: 물결이 판정 고리 글자 바로 바깥(px)에서 태어나 맞는 끝까지 (포개진 글자가 다른 글자로 보였다, 메인 12-26)
const ZIG := 0.22         ## 넓게 두 줄 지그재그: 띠 가운데에서 안·바깥으로 벌어지는 띠 폭의 몫
const ZIG_SIZE := 0.67    ## 지그재그 줄의 글자 크기 (한 줄일 때의 몫)
const INNER_K := 1.7      ## 넓게 3·4장에서 안쪽(판정) 줄 글자 크기 배율 (메인 12-26: 콩알만 하지 않게)
const INNER_PUSH := 10.0  ## 안쪽 줄을 바깥으로 미는 px (두 줄 사이 빈 띠를 줄인다, 그림만)
const OUTER_MAX_K := 1.5  ## 바깥 줄 글자는 안쪽 줄의 이 배를 넘지 않는다
const WAVE_GAP := 84.0   ## 물결 글자 사이 (px, 다 퍼졌을 때)
const WAVE_MORE := 3     ## 많이만 골랐을 때 한 장마다 물결에 더 서는 글자 수 (8·11·14·17: 줄은 그대로, 장마다 늘어 보이게, 메인 12-26)


## 패를 하나라도 골랐나.
static func picked(level: int) -> bool:
	return SkillRows.packed(level) and SkillRows.wide_of(level) + SkillRows.many_of(level) > 0


## 보이는 줄 자리: 넓게와 많이를 함께 골랐는데 줄이 하나뿐이면 물결이 설 줄을 판정 고리 자리에 더한다 (끝은 안 넓어진다).
## 많이만 골랐으면 물결 한 줄뿐: 더 바깥 줄은 맞는 끝보다 훨씬 밖에 서서, 글자에 닿아도 안 맞았다 (메인 12-26).
static func seats(offs: PackedFloat32Array, level: int) -> PackedFloat32Array:
	if picked(level) and SkillRows.wide_of(level) > 0 and SkillRows.many_of(level) > 0 and offs.size() == 1:
		offs.append(0.0)
	if picked(level) and SkillRows.wide_of(level) == 0 and offs.size() > 1:
		return offs.slice(0, 1)
	return offs


## 고리가 도는 동안 패를 더 골랐으면 이어 쓸 때 보이는 줄을 새 모습으로 바꾼다 (판정 고리는 그대로). 덜 고른 세종이 이으면 그대로 둔다.
static func refresh(o: OrbitGlyphs, s: JeongeumSkill, ctx: SkillContext) -> void:
	if s.band_gap <= 0.0 or not picked(s.vfx_level) or cards(s.vfx_level) <= cards(int(o.get_meta(&"level", 0))):
		return
	for e in o.echoes:
		if is_instance_valid(e):
			e.queue_free()
	o.echoes.clear()
	s.echo_rings(ctx, o, o.global_position, o.follow if is_instance_valid(o.follow) else null)


static func cards(level: int) -> int:
	return SkillRows.wide_of(level) + SkillRows.many_of(level) if SkillRows.packed(level) else 0


## 보이는 줄 o (k = 0부터)를 이 기술의 패에 맞춘다. 0장이거나 줄 구실이 없으면 그대로.
static func dress(o: OrbitGlyphs, inner: OrbitGlyphs, level: int, k: int) -> void:
	if not SkillRows.packed(level):
		return
	var wide := SkillRows.wide_of(level)
	var many := SkillRows.many_of(level)
	o.set_meta(SjBand.CLEAR, true)
	if wide > 0 and k == 0:
		var size := 1.0 + BIG * wide
		var band: GlyphWideBand = GlyphWideBand.of(inner)
		if band != null and band.width > 0.0:  # 31: 글자 줄이 맞는 띠의 한가운데에서 띠 폭(95%)만큼 크게 — 그림 = 판정 폭
			size = clampf(band.width * 0.95 / (OrbitGlyphs.GLYPH_PX * o.glyph_scale), 1.0, 3.2)
			var zig := o.rows >= 3 and many == 0  # 둘째 줄이 있으면 안·바깥에 번갈아 서서 띠를 채운다 (줄 수는 그대로)
			if zig:
				size *= ZIG_SIZE
			size = minf(size, OUTER_MAX_K * inner.glyph_scale / o.glyph_scale)
			o.glyph_scale *= size
			o.glyph_color.a = 1.0
			consonants(o, inner)
			o.draw_offset = GlyphWideBand.layout_r(inner.radius, inner.glyph_radius, band.width) + (band.width * ZIG if zig else 0.0) - o.radius
			thin(o, size)
		else:
			o.glyph_scale *= size
			o.glyph_color.a = 1.0
			consonants(o, inner)
			o.draw_offset = -EDGE_IN * minf(wide / 4.0, 1.0)
			thin(o, size)
	elif wide > 0 and many == 0 and k == 1 and o.rows >= 3 and GlyphWideBand.of(inner) != null:
		var band2: GlyphWideBand = GlyphWideBand.of(inner)
		var sz := clampf(band2.width * 0.95 / (OrbitGlyphs.GLYPH_PX * o.glyph_scale), 1.0, 3.2) * ZIG_SIZE
		sz = minf(sz, OUTER_MAX_K * inner.glyph_scale / o.glyph_scale)
		o.glyph_scale *= sz
		o.glyph_color.a = 1.0
		consonants(o, inner)
		o.glyphs = o.glyphs.substr(1) + o.glyphs.substr(0, 1)  # 바깥 줄과 글자가 어긋나게
		o.draw_offset = GlyphWideBand.layout_r(inner.radius, inner.glyph_radius, band2.width) - band2.width * ZIG - o.radius
		thin(o, sz * 1.15)
	elif many > 0 and k == (1 if wide > 0 else 0):
		o.wave_r = inner.radius
		var span := Vector2(WAVE_FROM, 1.0) if wide > 0 else Vector2.ONE + WAVE_OUT / inner.radius
		o.set_meta(&"wave_span", span)
		o.draw_offset = o.wave_r * span.x - o.radius
		o.glyph_scale *= WAVE_SIZE
		o.glyph_color.a = 1.0
		consonants(o, inner)
		var more := WAVE_MORE * (many - 1) if wide == 0 else 0
		thin(o, maxf(o.glyphs.length() / (TAU * inner.radius / WAVE_GAP + more), 1.0))


## 넓게만 3장 이상(둘째 줄이 있는 모습)이면 안쪽 판정 줄 글자를 키우고 살짝 바깥으로 민다 (그림만, 글자 수·판정 그대로). 바꿨으면 true.
static func boost_inner(inner: OrbitGlyphs, level: int, rows: int) -> bool:
	if not SkillRows.packed(level) or SkillRows.wide_of(level) <= 0 or SkillRows.many_of(level) > 0 or rows < 3 or inner._band:
		return false
	inner.set_meta(SjBand.CLEAR, true)
	inner.glyph_scale *= INNER_K
	inner.draw_offset += INNER_PUSH
	return true


## 큰 줄은 가운데 줄과 같은 닿소리로 (홀소리 ㅡㅣ는 크게 쓰면 글자가 아니라 막대로 읽힌다).
static func consonants(o: OrbitGlyphs, inner: OrbitGlyphs) -> void:
	var base := inner.glyphs.substr(0, inner.hit_count) if inner.hit_count > 0 else inner.glyphs
	var s := ""
	for i in o.glyphs.length():
		s += base[i % base.length()]
	o.glyphs = s


## 글자를 1/by로 성기게 (판정 점 수 hit_count는 그대로). 고르게 다시 둘러선다.
static func thin(o: OrbitGlyphs, by: float) -> void:
	if o._band:  # 이미 그린 줄은 글자 수를 못 바꾼다
		return
	var n := maxi(roundi(o.glyphs.length() / maxf(by, 1.0)), maxi(o.hit_count, 6))
	if n >= o.glyphs.length():
		return
	o.glyph_stagger *= float(o.glyphs.length()) / n
	o.glyphs = o.glyphs.substr(0, n)


## 순수: 물결의 (반지름, 진하기). 칠 때(interval)마다 새로 태어나 퍼지며 옅어진다.
static func wave_at(age: float, interval: float, r: float, span := Vector2(WAVE_FROM, 1.0)) -> Vector2:
	var p := fposmod(maxf(age, 0.0), interval) / maxf(interval, 0.01)
	return Vector2(r * lerpf(span.x, span.y, 1.0 - (1.0 - p) * (1.0 - p)), smoothstep(0.0, 0.12, p) * (1.0 - smoothstep(0.55, 1.0, p)))


## 매 틱 (줄을 그린 뒤): 물결 줄의 자리와 진하기. 치는 박자의 밝음도 같이 옅어져야 끝에서 튀지 않는다.
static func ripple(o: OrbitGlyphs) -> void:
	var w := wave_at(o._age + o.row_late, o.hit_interval, o.wave_r, o.get_meta(&"wave_span", Vector2(WAVE_FROM, 1.0)))
	o.draw_offset = w.x - o.radius
	if o._band:
		var m := o._band.material as ShaderMaterial
		m.set_shader_parameter("strength", w.y)
		m.set_shader_parameter("heat", w.y * 0.6)
