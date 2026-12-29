class_name GlyphWideBand
extends Node2D
## 정음진 '넓게'의 바깥 띠 (31, 메인 12-25): 고리를 통째로 밖으로 옮기지 않고, 0장의 안쪽 자리는 그대로 두고 그 바깥으로 맞는 띠가 한 장마다 두꺼워진다.
## 띠 안의 글자 점은 0장과 같은 비율(둘레의 80%)로 돌며 같은 간격(hit_interval)·같은 피해로 친다. 같은 적은 안쪽 고리와 한 간격에 한 번만 (같은 _last_hit).
## 그림은 없다 (보이는 글자 줄은 GlyphRows·SjBand가 그대로).

## 둘레 중 글자 점이 덮는 몫 (0장 정음진 = 6점 × 지름 ≈ 0.8).
const COVER := 0.8
const MAX_SPOTS := 24

var inner: OrbitGlyphs
var width := 0.0  ## 바깥으로 늘어난 띠 폭 (px)
var _r := 0.0  ## 띠 가운데 반지름
var _h := 0.0  ## 띠 반폭 = 글자 점의 판정 반지름
var _n := 0


## 이 고리에 붙은 띠 (없으면 null). get_meta의 기본값 null은 "없음"으로 읽혀 오류 줄이 찍힌다: has_meta로 먼저 묻는다.
static func of(ring: Node) -> GlyphWideBand:
	if not ring.has_meta(&"wide_band"):
		return null
	var band: GlyphWideBand = MetaRef.valid(ring.get_meta(&"wide_band"))
	return band


## 안쪽 고리 바깥에 폭 w의 띠를 붙인다 (이미 있으면 폭만 바꾼다). w <= 0이면 지운다.
static func attach(ring: OrbitGlyphs, w: float) -> void:
	if ring == null or not is_instance_valid(ring):
		return
	w = capped(ring.radius, ring.glyph_radius, w)
	var old := of(ring)
	if w <= 0.0:
		if old:
			old.queue_free()
		return
	var b := old if old else GlyphWideBand.new()
	b.inner = ring
	b.set_width(w)
	if old == null:
		ring.set_meta(&"wide_band", b)
		TickDelay.hold(b, ring.get_parent())
		ring.get_parent().add_child(b)
		b.global_position = ring.global_position


func set_width(w: float) -> void:
	width = w
	_h = w * 0.5
	_r = layout_r(inner.radius, inner.glyph_radius, w)
	_n = spots(_r, _h)


## 순수: 맞는 범위의 끝(free_radius_cap)이 걸린 판이면 닿는 끝(반지름 + 글자 반지름 + 띠 폭)이 그 끝을 넘지 않게 띠 폭을 줄인다.
static func capped(radius: float, glyph_radius: float, w: float) -> float:
	var cap := SkillGrowthData.get_default().free_radius_cap
	if CardFree.range_capped() and cap > 0.0:
		return clampf(cap - radius - glyph_radius, 0.0, w)
	return w


## 순수: 띠 가운데 반지름 = 안쪽 고리 맞는 끝(반지름 + 글자 반지름) + 반폭.
static func layout_r(radius: float, glyph_radius: float, w: float) -> float:
	return radius + glyph_radius + w * 0.5


## 순수: 둘레의 COVER만큼 덮는 글자 점 수 (반폭 h인 원 n개).
static func spots(r: float, h: float) -> int:
	return clampi(ceili(COVER * PI * r / maxf(h, 1.0)), 6, MAX_SPOTS)


## 순수: 넓게 넷째 장은 바깥 띠가 다시 맞는 간격을 줄여 40명 떼에서도 셋째 장보다 늘게 한다 (메인 12-26: 넷째 장이 헛장이 되지 않게). 그 아래는 1.
const WIDE4_GAP_K := 0.88


static func gap_k(level: int) -> float:
	return WIDE4_GAP_K if SkillRows.packed(level) and SkillRows.wide_of(level) >= 4 else 1.0


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(inner) or inner.is_queued_for_deletion() or inner.fading or inner.ctx == null:
		queue_free()
		return
	global_position = inner.global_position
	var now := inner._age
	for p in positions(now):
		for en in inner.ctx.enemies_in_radius(p, _h):
			if not en.health.is_alive():
				continue
			var id := en.get_instance_id()
			if now - float(inner._last_hit.get(id, -INF)) < inner.hit_interval * gap_k(int(inner.get_meta(&"level", 0))) or (inner.single and GlyphSingle.busy(inner, id)):
				continue
			inner._last_hit[id] = now
			if inner._hit(en, now):
				inner.hits += 1


## 이 나이의 글자 점 자리 (안쪽 고리와 같은 방향·빠르기로 돈다).
func positions(age: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in _n:
		out.append(global_position + Vector2.from_angle(age * inner.spin_speed + TAU * i / _n) * _r)
	return out
