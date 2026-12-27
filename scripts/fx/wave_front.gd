class_name WaveFront
extends StrikeField
## 밀려가는 물마루 하나 (33, WaveFrontData): 위에서 내려다본 물 한 장이 짙은 물몸·말린 마루·발치 그늘로 이어져 나아간다. 칠 때 물마루가 영웅 자리를 지나 살 곳 줄 앞에서 멈추고 물이 빠진다.
## 물은 몸 아래, 튀는 물방울만 몸 위. 발치 그늘까지 판정 끝을 넘지 않는다 (셰이더의 limit, 어느 쪽으로 가든).

const SHADER := preload("res://shaders/wave_front.gdshader")
const LIP := 0.5  ## 마루 앞 발치 그늘까지 (키의), wave_front.gdshader와 같다
const ACROSS := 120
const DEEP := 20  ## 셰이더가 접는 자리 0.55·0.9가 그물 줄에 꼭 맞게


## 물마루가 멈추는 자리 (가운데에서 px): 발치까지 판정 안.
func reach() -> float:
	var a := d as WaveFrontData
	return exit - EDGE - a.height * LIP


## 물몸 길이: 화면 뒤끝까지 물이 찬다 (펼친 폴드는 넓다). 뒤쪽 끝은 붓이 마르는 자리라 그만큼 더.
func body_px() -> float:
	var back := 0.0
	for c: Vector2 in _corners():
		back = maxf(back, (center - c).dot(dir))
	return maxf((d as WaveFrontData).trail, (back + reach()) / 0.85)


func _corners() -> Array[Vector2]:
	return [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]


func _lay() -> void:
	var a := d as WaveFrontData
	put(center, 0.0, a.height, 0.0, Color(1, 1, 1, 1))
	for i in a.drops:
		var s := (i + VfxRng.range_f(0.1, 0.9)) / a.drops
		put(center, VfxRng.range_f(0.0, 0.16), a.height * VfxRng.range_f(0.5, 1.0), VfxRng.range_f(-0.5, 0.5), Color(1.0, s, VfxRng.f(), 0.0))


## 물은 한 장, 물방울은 작은 띠들: 따로 그려 헛도는 꼭짓점이 없게 (그리기 둘).
func _build() -> void:
	_layer(_many(_rows.filter(func(r: Dictionary) -> bool: return is_sheet(r)), _mesh()), false)
	_layer(_many(_rows.filter(func(r: Dictionary) -> bool: return not is_sheet(r)), strips([0, 2])), true)


static func is_sheet(r: Dictionary) -> bool:
	return (r["col"] as Color).a > 0.5


## 물결 그물 한 장: x -1..1, y 뒤 0 → 앞 1.
func _mesh() -> Mesh:
	var v := PackedVector2Array()
	var idx := PackedInt32Array()
	for y in DEEP + 1:
		for x in ACROSS + 1:
			v.append(Vector2(float(x) / ACROSS * 2.0 - 1.0, float(y) / DEEP))
			if x > 0 and y > 0:
				var o := v.size() - 1
				idx.append_array([o - ACROSS - 2, o - ACROSS - 1, o, o - ACROSS - 2, o, o - 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _params(m: ShaderMaterial) -> void:
	var a := d as WaveFrontData
	m.set_shader_parameter("dir", dir)
	m.set_shader_parameter("travel", Vector3(0.0, maxf(reach(), 1.0), a.speed))
	m.set_shader_parameter("limit", exit - EDGE)
	m.set_shader_parameter("rough", a.rough)
	m.set_shader_parameter("lead", a.lead)
	m.set_shader_parameter("trail", body_px())
	m.set_shader_parameter("swell", a.swell)
	var far := 0.0  # 가운데에서 가장 먼 구석까지: 영웅이 화면 가에 있어도 물마루가 끊겨 보이지 않게
	for c: Vector2 in _corners():
		far = maxf(far, c.distance_to(center))
	m.set_shader_parameter("half_len", far)
