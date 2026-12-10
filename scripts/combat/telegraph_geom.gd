class_name TelegraphGeom
extends RefCounted
## 예고 그림 모양 계산 (TelegraphPaint에서 뗌, 400줄 규칙): 부채꼴 꼭짓점·꺾은선 잘게 나누기. 그리기 없음.


## 온 바퀴(회전 베기 360°)는 꼭지 없는 원: 겹친 옆변이 있으면 채움 삼각분할이 실패해 안 그려진다.
static func sector(origin: Vector2, a0: float, half: float, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if half > PI - 0.01:
		for i in 64:
			pts.append(origin + Vector2.from_angle(a0 + TAU * i / 64.0) * radius)
		return pts
	pts.append(origin)
	for i in 17:
		pts.append(origin + Vector2.from_angle(a0 - half + 2.0 * half * i / 16.0) * radius)
	return pts


## 닫힌 꺾은선을 step(px)마다 잘게 (붓 획 한 토막 길이).
static func dense(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / step))
		for j in n:
			out.append(a.lerp(b, float(j) / n))
	out.append(pts[pts.size() - 1])
	return out
