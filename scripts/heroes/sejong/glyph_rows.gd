class_name GlyphRows
extends RefCounted
## 정음진 패의 보이는 글자 줄 (31, 메인 12-25 "완성이 0장보다 작은 글자가 더 많을 뿐이라 한눈에 안 다르다"): 그림만, 판정 점과 때는 그대로.
##  - 넓게: 고리의 줄들이 맞는 끝을 따라 함께 커지고 글자 사이가 벌어진다 (맨 바깥 줄 = 맞는 끝, 글자는 조금만 커짐).
##  - 많이: 한 줄이 칠 때마다 가운데에서 판정 고리까지 퍼지는 글자 물결이 된다.
##  - 작은 글자는 둘 중 하나라도 고르면 성기게. 줄 수(그리기)는 늘지 않는다.

const BIG := 0.1         ## 넓게 한 장마다 글자가 커지는 몫 (4장 1.4배): 글자는 크게 뭉개지 않고 고리가 커지며 사이가 벌어진다 (메인 12-26)
const OUTER_N := 17      ## 넓게 바깥 줄의 글자 수 = 0장과 같다: 고리가 커질수록 글자 사이가 벌어진다
const INNER_AT := 0.63   ## 넓게 안쪽 줄의 자리 (맞는 끝의 몫, 0장 110 ÷ 174)
const MID_AT := 0.82     ## 넓게 3·4장에 하나 더 서는 가운데 줄의 자리
const THIN := 1.6        ## 작은 글자의 성긴 정도
const WAVE_SIZE := 1.3      ## 메인 12-26: 2배는 가운데에서 겹쳐 한 덩어리로 적을 덮었다
const WAVE_FROM := 0.65   ## 물결이 태어나는 자리 (판정 반지름의 몫)
const WAVE_OUT := Vector2(32, 53)  ## 많이만 골랐을 때: 물결이 판정 고리 글자 바로 바깥(px)에서 태어나 맞는 끝까지 (포개진 글자가 다른 글자로 보였다, 메인 12-26)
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
	o.set_meta(SjBand.BOLD, true)
	if wide > 0 and (k == 0 or many == 0):
		o.glyph_scale *= 1.0 + BIG * wide
		o.glyph_color.a = 1.0
		consonants(o, inner)
		if k > 0:  # 가운데 줄은 바깥 줄과 글자가 어긋나게
			o.glyphs = o.glyphs.substr(1) + o.glyphs.substr(0, 1)
		o.draw_offset = edge(inner) * (1.0 if k == 0 else MID_AT) - o.radius
		thin(o, o.glyphs.length() / (OUTER_N * (1.0 if k == 0 else MID_AT)))
	elif many > 0 and k == (1 if wide > 0 else 0):
		o.wave_r = inner.radius
		var span := Vector2(WAVE_FROM, (inner.radius + inner.draw_offset) / inner.radius) if wide > 0 else Vector2.ONE + WAVE_OUT / inner.radius
		o.set_meta(&"wave_span", span)
		o.draw_offset = o.wave_r * span.x - o.radius
		o.glyph_scale *= WAVE_SIZE
		o.glyph_color.a = 1.0
		consonants(o, inner)
		var more := WAVE_MORE * (many - 1) if wide == 0 else 0
		thin(o, maxf(o.glyphs.length() / (TAU * inner.radius / WAVE_GAP + more), 1.0))


## 순수: 이 고리가 맞히는 끝 (바깥 띠까지).
static func edge(inner: OrbitGlyphs) -> float:
	var band: GlyphWideBand = GlyphWideBand.of(inner)
	return inner.radius + inner.glyph_radius + (band.width if band else 0.0)


## 넓게를 고르면 안쪽 판정 줄도 맞는 끝을 따라 함께 커진다 (그림만, 판정 점 그대로). 도는 중에 패를 더 골라 다시 불러도 겹쳐 커지지 않는다.
static func spread_inner(inner: OrbitGlyphs, level: int) -> void:
	if not SkillRows.packed(level):
		return
	inner.set_meta(SjBand.BOLD, true)
	if SkillRows.wide_of(level) <= 0:
		return
	inner.set_meta(SjBand.CLEAR, true)
	inner.draw_offset = edge(inner) * INNER_AT - inner.radius
	if not inner._band and not inner.has_meta(&"spread"):  # 이미 그린 줄은 글자 크기를 못 바꾼다
		inner.set_meta(&"spread", true)
		inner.glyph_scale *= 1.0 + BIG * SkillRows.wide_of(level)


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
