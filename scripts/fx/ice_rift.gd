class_name IceRift
extends StrikeField
## 이만주 필살의 세 갈래 금 (33, IceRiftData): 금이 기어가고 → 칠 때 영웅 자리의 큰 얼음 창부터 금을 따라 바깥으로 달리며 솟고 → 깨져 가라앉는다.
## 금 사이(살 곳)에는 창끝도 넘지 않는다.

const SHADER := preload("res://shaders/ice_rift.gdshader")
const FAR_PX := 860.0


func _mesh() -> Mesh:
	return strips([4, 5, 2])  # 바닥의 금 · 얼음 창 · 튀는 얼음 조각


func _params(m: ShaderMaterial) -> void:
	var a := d as IceRiftData
	m.set_shader_parameter("creep", a.creep)
	m.set_shader_parameter("grow", a.grow)


## 금 셋의 쪽 (PilsalShape.zones RAYS와 같다).
static func rays(way: Vector2) -> PackedVector2Array:
	return PackedVector2Array([-way, -way.rotated(TAU / 3.0), -way.rotated(TAU * 2.0 / 3.0)])


func _lay() -> void:
	var a := d as IceRiftData
	var side := 1.0 if VfxRng.f() < 0.5 else -1.0
	_spike(center + Vector2(-58.0 * side, 6.0), a.lead_px, -0.34 * side, 0.0, 1.0)
	_spike(center + Vector2(60.0 * side, -14.0), a.lead_px * 0.7, 0.42 * side, 0.015, 0.9)
	_spike(center + Vector2(18.0 * side, 62.0), a.lead_px * 0.36, 0.2 * side, 0.03, 0.6)
	for ray in rays(dir):
		var over := ray.orthogonal()
		var wander := 0.0
		var s := 0.0
		while s < FAR_PX:  # 금: 꺾이며 이어지는 마디
			var next := clampf(wander + VfxRng.range_f(-34.0, 34.0), -42.0, 42.0)
			var from := center + ray * s + over * wander
			var to := center + ray * (s + a.crack_px) + over * next
			put(from, s / FAR_PX, 0.0, 0.0, Color(1.0, fposmod((to - from).angle() / TAU, 1.0), from.distance_to(to) / 400.0, clampf(1.0 - s / 1100.0, 0.3, 1.0)))
			wander = next
			s += a.crack_px
		s = 84.0
		while s < FAR_PX:
			for lane: float in [0.0, -1.0, 1.0]:
				var spine := lane == 0.0
				var px := VfxRng.range_f(a.spine_px.x, a.spine_px.y) if spine else VfxRng.range_f(a.edge_px.x, a.edge_px.y)
				var at := center + ray * (s + VfxRng.range_f(-20.0, 20.0)) + over * (lane * VfxRng.range_f(48.0, 104.0) + VfxRng.range_f(-22.0, 22.0))
				_spike(at, px, clampf(ray.x * 0.42 + lane * over.x * 0.22 + VfxRng.range_f(-0.16, 0.16), -0.6, 0.6), s / a.ripple + (0.0 if spine else 0.03), 0.6 if spine else 0.0)
			s += a.step_px


func _spike(at: Vector2, px: float, lean: float, late: float, chips: float) -> void:
	var up := Vector2(sin(lean), -cos(lean))
	while px > 34.0 and not fits(at, up * px * 1.16):
		px *= 0.85
	if px > 34.0:
		if not (fits(at, Vector2(0.75, -1.1) * px) and fits(at, Vector2(-0.75, -1.1) * px)):
			chips = 0.0  # 조각이 금 사이로 튀지 않게
		put(at, late, px, lean, Color(1.0, 0.0, 0.0, chips))
