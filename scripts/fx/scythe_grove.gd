class_name ScytheGrove
extends StrikeField
## 죽림공 필살의 엇갈린 낫 (33, ScytheGroveData): 굳을 때 두 줄에 대가 솟아 서고 → 칠 때 첫 낫 자국이 훑으며 벤 차례대로 윗동이 튕겨 넘어가고 →
## 한 박자 뒤 둘째가 가로지른다. 잎은 낫이 간 쪽으로 쓸려 날린다. 대도 잎도 두 줄 안에만 (살 곳 = 줄 사이).

const SHADER := preload("res://shaders/scythe_grove.gdshader")
const HALF := 600.0  # 줄 하나의 반 길이
const ROOM := 52.0  # 대 사이
const CLEAR := 74.0  # 영웅 둘레는 비운다


func _mesh() -> Mesh:
	return strips([30, 1, 5, 3, 3, 3, 3, 3, 3, 3])  # 낫 자국 · 밑동 · 윗동 · 달린 잎 여섯 · 날리는 잎


func _params(m: ShaderMaterial) -> void:
	var a := d as ScytheGroveData
	m.set_shader_parameter("stem_tex", a.stem_tex)
	m.set_shader_parameter("stem_rect", Vector4(a.stem_rect.position.x, a.stem_rect.position.y, a.stem_rect.size.x, a.stem_rect.size.y))
	m.set_shader_parameter("sweep", a.sweep)
	m.set_shader_parameter("born", _hit_at)


## 낫 둘이 가는 쪽 (화면 위에서 아래로).
static func aims(way: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for aim: Vector2 in [way, way.orthogonal()]:
		out.append(-aim if aim.y < 0.0 else aim)
	return out


func _lay() -> void:
	var a := d as ScytheGroveData
	var both := aims(dir)
	for i in 2:
		var aim := both[i]
		var over := aim.orthogonal()
		var late := a.next if i == 1 else -a.lead
		var turn := fposmod(aim.angle() / TAU, 1.0)
		put(center, late, a.cut_px, HALF, Color(0.0, turn, float(i), 1.0))
		put(center - over * 34.0, late + 0.018, a.cut_px * 0.4, HALF * 0.86, Color(0.0, turn, float(i), 1.0))
		var feet: Array[Vector2] = []
		for tries in a.stalks * 14:
			if feet.size() >= a.stalks:
				break
			var s := VfxRng.range_f(-HALF * 0.95, HALF * 0.95)
			var at := center + aim * s + over * VfxRng.range_f(-exit + EDGE, exit - EDGE)
			if not area.has_point(at) or at.distance_to(center) < CLEAR or feet.any(func(p: Vector2) -> bool: return p.distance_to(at) < ROOM):
				continue
			var big := feet.size() % 4 == 0
			var h := a.tall.y * VfxRng.range_f(0.85, 1.0) if big else VfxRng.range_f(a.tall.x, a.tall.y * 0.6)
			if at.y > center.y and absf(at.x - center.x) < 100.0:
				h = minf(h, (at.y - center.y) * 0.8)  # 앞에 선 대는 영웅을 안 가리게 짧게
			while h > 66.0 and not (fits(at, Vector2(0.0, -h)) and fits(at, Vector2(0.0, -h) * 0.9 + aim * h * 0.5)):
				h *= 0.9
			if h <= 66.0:
				continue
			feet.append(at)
			var wide := a.half_px.y * VfxRng.range_f(0.85, 1.0) if big else lerpf(a.half_px.x, a.half_px.y * 0.7, VfxRng.f())
			put(at, late + s / a.sweep, h, wide, Color(1.0, turn, VfxRng.f(), 1.0))
		for n in a.leaves:
			var s := VfxRng.range_f(-HALF, HALF)
			var at := center + aim * s + over * VfxRng.range_f(-exit * 0.7, exit * 0.7)
			if area.has_point(at) and fits(at, Vector2.ZERO):
				put(at, late + s / a.sweep + VfxRng.range_f(0.0, 0.05), a.leaf_px * VfxRng.range_f(0.55, 1.25), VfxRng.range_f(70.0, 240.0), Color(0.5, turn, VfxRng.f(), float(n % 3 == 0)))
