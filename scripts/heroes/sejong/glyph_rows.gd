class_name GlyphRows
extends RefCounted
## 정음진 패의 보이는 글자 줄 (31, 메인 12-25 "완성이 0장보다 작은 글자가 더 많을 뿐이라 한눈에 안 다르다"): 그림만, 판정 점과 때는 그대로.
##  - 넓게: 바깥 줄이 장마다 큰 글자가 되고 수는 그만큼 준다 (판정 끝 안쪽에 선다).
##  - 많이: 한 줄이 칠 때마다 가운데에서 판정 고리까지 퍼지는 글자 물결이 된다.
##  - 작은 글자는 둘 중 하나라도 고르면 성기게. 줄 수(그리기)는 늘지 않는다.

const BIG := 0.35        ## 넓게 한 장마다 바깥 글자가 커지는 몫 (4장 2.4배)
const EDGE_IN := 22.0    ## 큰 글자 줄을 안으로 당기는 px (4장 기준): 글자 끝이 맞는 끝을 크게 넘지 않게
const THIN := 1.6        ## 작은 글자의 성긴 정도
const WAVE_SIZE := 1.5
const WAVE_FROM := 0.3   ## 물결이 태어나는 자리 (판정 반지름의 몫)
const WAVE_GAP := 58.0   ## 물결 글자 사이 (px, 다 퍼졌을 때)


## 보이는 줄 o (k = 0부터)를 이 기술의 패에 맞춘다. 0장이거나 줄 구실이 없으면 그대로.
static func dress(o: OrbitGlyphs, inner: OrbitGlyphs, level: int, k: int) -> void:
	if not SkillRows.packed(level):
		return
	var wide := SkillRows.wide_of(level)
	var many := SkillRows.many_of(level)
	if wide > 0 and k == 0:
		var size := 1.0 + BIG * wide
		o.glyph_scale *= size
		o.glyph_color.a = 1.0
		o.draw_offset = -EDGE_IN * minf(wide / 4.0, 1.0)
		thin(o, size)
	elif many > 0 and k == (1 if wide > 0 else 0):
		o.wave_r = inner.radius
		o.glyph_scale *= WAVE_SIZE
		o.glyph_color.a = 1.0
		thin(o, maxf(o.glyphs.length() * WAVE_GAP / (TAU * inner.radius), 1.0))


## 글자를 1/by로 성기게 (판정 점 수 hit_count는 그대로). 고르게 다시 둘러선다.
static func thin(o: OrbitGlyphs, by: float) -> void:
	var n := maxi(roundi(o.glyphs.length() / maxf(by, 1.0)), 6)
	if n >= o.glyphs.length():
		return
	o.glyph_stagger *= float(o.glyphs.length()) / n
	o.glyphs = o.glyphs.substr(0, n)


## 순수: 물결의 (반지름, 진하기). 칠 때(interval)마다 새로 태어나 퍼지며 옅어진다.
static func wave_at(age: float, interval: float, r: float) -> Vector2:
	var p := fposmod(maxf(age, 0.0), interval) / maxf(interval, 0.01)
	return Vector2(r * lerpf(WAVE_FROM, 1.0, 1.0 - (1.0 - p) * (1.0 - p)), smoothstep(0.0, 0.12, p) * (1.0 - smoothstep(0.55, 1.0, p)))


## 매 틱: 물결 줄의 자리와 진하기.
static func ripple(o: OrbitGlyphs) -> void:
	var w := wave_at(o._age + o.row_late, o.hit_interval, o.wave_r)
	o.draw_offset = w.x - o.radius
	if o._band:
		(o._band.material as ShaderMaterial).set_shader_parameter("strength", w.y)
