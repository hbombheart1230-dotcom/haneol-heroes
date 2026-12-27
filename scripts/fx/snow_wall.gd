class_name SnowWall
extends StrikeField
## 모용희 필살의 눈보라 벽 (33, SnowWallData): 굳으면 바람 획이 한쪽으로 흐르고 → 칠 때 영웅 자리의 큰 눈마루가 덮치며 눈벽이 한쪽에서
## 다른 쪽으로 화면을 쓸고 → 가루로 흩어진다. 길 안에는 아무것도 없다.

const SHADER := preload("res://shaders/snow_wall.gdshader")
## 키 1일 때 일어서고 말리는 동안 지나는 곳의 테 (말리는 쪽 +x, snow_wall.gdshader의 식에서 잰 볼록 껍질)
const HULL: Array[Vector2] = [Vector2(-0.57, 0.0), Vector2(-0.51, -0.15), Vector2(-0.38, -0.42), Vector2(-0.23, -0.65), Vector2(-0.05, -0.85), Vector2(0.15, -0.99),
	Vector2(0.38, -1.08), Vector2(0.61, -1.09), Vector2(0.82, -1.03), Vector2(1.0, -0.91), Vector2(1.13, -0.74), Vector2(1.18, -0.65), Vector2(0.57, 0.0)]


func _mesh() -> Mesh:
	return strips([6, 10, 3])  # 바람 획 · 눈마루 · 흩는 가루


func _params(m: ShaderMaterial) -> void:
	var a := d as SnowWallData
	m.set_shader_parameter("rise", a.rise)
	m.set_shader_parameter("wind", a.wind)


func _lay() -> void:
	var a := d as SnowWallData
	var to := -signf((dir if dir.y < 0.0 else -dir).x)  # 눈보라가 가는 쪽: 위쪽 길이 기운 반대로 (큰 것이 길에 안 걸리게)
	if to == 0.0:
		to = 1.0 if VfxRng.f() < 0.5 else -1.0
	for q: Vector3 in [Vector3(60.0, 26.0, 1.0), Vector3(-150.0, 60.0, 0.6)]:  # 영웅 자리에서 가장 크게, 바람 위쪽에 하나 더
		var at := center + Vector2(q.x * to, q.y)
		for i in 14:
			if clear(at, a.lead_px * q.z, to):
				break
			at.x += signf(q.x) * to * 14.0
		_crest(at, a.lead_px * q.z, to, 1.0, 0.0)
	for at in cells():
		var from := at - center
		if from.length() < 90.0:
			continue
		var deep := clampf((absf(from.dot(dir.orthogonal())) - size) / 260.0, 0.0, 1.0)  # 길에서 멀수록 높다: 벽이 겹겹이
		_crest(at, lerpf(a.crest_px.x, a.crest_px.y, clampf(deep * 0.7 + VfxRng.f() * 0.45, 0.0, 1.0)), to, 0.5)


## 이 키의 눈마루가 일어서서 말리는 내내 길을 안 건드리나.
func clear(at: Vector2, px: float, curl: float) -> bool:
	return HULL.all(func(q: Vector2) -> bool: return fits(at, Vector2(q.x * curl, q.y) * px))


func _crest(at: Vector2, px: float, to: float, powder: float, due_at := NAN) -> void:
	while px > 44.0 and not clear(at, px, to):
		px *= 0.85
	if px <= 44.0:
		return
	var a := d as SnowWallData
	var late := maxf((at.x - center.x) * to / a.ripple, -a.early) + VfxRng.range_f(0.0, 0.03) if is_nan(due_at) else due_at  # 한쪽에서 다른 쪽으로: 영웅 자리가 치는 순간
	var push := a.push_px if clear(at - Vector2(a.push_px * to, 0.0), px, to) and clear(at + Vector2(a.push_px * 0.7 * to, 0.0), px, to) else 0.0
	var gust := a.gust_px * VfxRng.range_f(0.6, 1.0)
	var flow := Vector2(to, 0.12)
	if not fits(at, flow * gust) or not fits(at, -flow * gust * 0.4) or VfxRng.f() < 0.45:
		gust = 0.0
	put(at, late, px, to * VfxRng.range_f(0.82, 1.0), Color(push / 100.0, fposmod(flow.angle() / TAU, 1.0), gust / 400.0, powder))
