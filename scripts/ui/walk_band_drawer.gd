class_name WalkBandDrawer
extends RefCounted
## 걸음 기운 표시 (사용자 2026-12-01): 왼쪽 아래 노란 내닫기 칸 줄을 두르는 고리가 걸으면 조용히 차고,
## 다 차면 찬 노란 칸 하나가 파란 칸(긴 내닫기)이 된다 — 파랑 + 은은한 빛 + 겹 테두리 (색만이 아니라 모양으로도 구분),
## 바뀌는 순간만 그 칸이 반짝. 읽기 전용 (누르는 곳 아님). 값은 WalkChargeData. 노란 칸 자체는 HUD가 그린다.

const SEGS := 64


## c: HUD, first: 첫 칸 중심, n: 칸 수, charges: 찬 칸 수, step: 칸 간격, r: 칸 반지름, w: 걸음 기운 (없으면 안 그림).
static func draw(c: CanvasItem, first: Vector2, n: int, charges: int, step: float, r: float, w: WalkCharge) -> void:
	if w == null or not w.data.enabled or n <= 0:
		return
	var d := w.data
	var rr := r + d.ring_gap
	var path := capsule(first, first + Vector2(step * (n - 1), 0), rr)
	c.draw_polyline(path, d.ring_track, d.ring_width, true)
	if w.k > 0.0:
		c.draw_polyline(part(path, w.k), d.ring_fill, d.ring_width, true)
	var blue := mini(w.stacks, charges)
	for j in blue:  # 찬 칸의 오른쪽 끝부터 파랑: 내닫기는 오른쪽 칸부터 비우니 파란 칸이 먼저 쓰여 보인다
		var i := charges - 1 - j
		var at := first + Vector2(step * i, 0)
		c.draw_circle(at, r * 1.45, d.pip_glow)  # 은은한 빛
		c.draw_circle(at, r * 0.82, d.pip_blue)
		c.draw_arc(at, r * 0.95, 0.0, TAU, 28, d.pip_edge, 2.5, true)  # 겹 테두리 (노란 칸은 한 겹)
		c.draw_arc(at, r * 1.18, 0.0, TAU, 28, Color(d.pip_edge, d.pip_edge.a * 0.6), 1.5, true)
		if j == blue - 1 and w.since_full < d.pip_flash:  # 막 바뀐 칸(파랑 줄의 왼쪽 끝)만 한 번 반짝
			var t := w.since_full / maxf(d.pip_flash, 0.01)
			c.draw_circle(at, r * (1.0 + 1.2 * t), Color(0.9, 0.96, 1.0, 0.8 * (1.0 - t)))
	if w.since_lost < d.pip_lost and w.lost_at >= 0 and w.lost_at < n:  # 그냥 빈 파란 칸: 오그라들며 옅어지고 겹 테두리가 퍼져 흩어짐
		var u := w.since_lost / maxf(d.pip_lost, 0.01)
		var at := first + Vector2(step * w.lost_at, 0)
		c.draw_circle(at, r * 0.82 * (1.0 - u), Color(d.pip_blue, 1.0 - u))
		c.draw_arc(at, r * (0.95 + 0.9 * u), 0.0, TAU, 28, Color(d.pip_edge, d.pip_edge.a * (1.0 - u)), 2.5, true)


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
