class_name WalkBandDrawer
extends RefCounted
## 걸음 기운 표시 (사용자 2026-12-01, 메인 기본값): 왼쪽 아래 노란 내닫기 고리 줄을 바깥에서 두르는 녹색 고리가 걸으면 차고,
## 다 차면 줄 오른쪽 녹색 단추에 쌓인 긴 내닫기 수(1~3)가 숫자로 뜬다 (하나 쌓일 때 번쩍). 읽기 전용 (누르는 곳 아님). 값은 WalkChargeData.

const SEGS := 64


## c: HUD, first: 첫 고리 중심, n: 고리 수, step: 고리 간격, r: 고리 반지름, w: 걸음 기운 (없으면 안 그림).
static func draw(c: CanvasItem, first: Vector2, n: int, step: float, r: float, w: WalkCharge) -> void:
	if w == null or not w.data.enabled or n <= 0:
		return
	var d := w.data
	var rr := r + d.ring_gap
	var a := first
	var b := first + Vector2(step * (n - 1), 0)
	var path := capsule(a, b, rr)
	c.draw_polyline(path, d.ring_track, d.ring_width, true)
	if w.k > 0.0:
		c.draw_polyline(part(path, w.k), d.ring_fill, d.ring_width, true)
	if w.stacks <= 0:
		return
	var at := b + Vector2(rr + d.badge_radius + 6.0, 0)
	c.draw_circle(at, d.badge_radius, d.badge_fill)
	c.draw_arc(at, d.badge_radius, 0.0, TAU, 32, d.ring_fill, 3.0, true)
	if w.since_full < d.badge_flash:  # 하나 쌓인 순간 번쩍
		var t := w.since_full / maxf(d.badge_flash, 0.01)
		c.draw_circle(at, d.badge_radius * (1.0 + 0.8 * t), Color(0.85, 1.0, 0.85, 0.7 * (1.0 - t)))
	var font: Font = (c as Control).get_theme_default_font() if c is Control else ThemeDB.fallback_font
	var fs := int(d.badge_radius * 1.3)
	var txt := str(w.stacks)
	var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	c.draw_string(font, at + Vector2(-sz.x * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, d.badge_text)


## 두 점을 잇는 알약 모양 둘레 (위 가운데에서 시계 방향으로 한 바퀴).
static func capsule(a: Vector2, b: Vector2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var mid := (a + b) * 0.5
	pts.append(Vector2(mid.x, a.y - rad))
	pts.append(Vector2(b.x, b.y - rad))
	for i in range(1, SEGS / 2):
		pts.append(b + Vector2.from_angle(-PI / 2 + PI * i / (SEGS / 2)) * rad)
	pts.append(Vector2(b.x, b.y + rad))
	pts.append(Vector2(a.x, a.y + rad))
	for i in range(1, SEGS / 2):
		pts.append(a + Vector2.from_angle(PI / 2 + PI * i / (SEGS / 2)) * rad)
	pts.append(Vector2(a.x, a.y - rad))
	pts.append(Vector2(mid.x, a.y - rad))
	return pts


## 둘레의 앞쪽 frac(0~1) 몫 (길이 기준, 곧은 변에서도 고르게 찬다).
static func part(path: PackedVector2Array, frac: float) -> PackedVector2Array:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var want := total * clampf(frac, 0.0, 1.0)
	var out := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		if seg >= want:
			out.append(path[i - 1].lerp(path[i], want / maxf(seg, 0.001)))
			return out
		want -= seg
		out.append(path[i])
	return out
