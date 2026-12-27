class_name WaveFront
extends StrikeField
## 밀려가는 물마루 하나 (33, WaveFrontData): 그물 한 장이 등·마루·말린 입술·앞면으로 접혀 나아간다. 칠 때 물마루가 영웅 자리를 지나 살 곳 줄 앞에서 부서진다.
## 물은 몸 아래, 튀는 물방울만 몸 위. 솟은 키와 말린 입술까지 판정 끝을 넘지 않는다 (셰이더의 limit, 어느 쪽으로 가든). burst = 필살이 아닌 데서 (오이당 배): 부채꼴로 한 번.

const SHADER := preload("res://shaders/wave_front.gdshader")
const LIP := 0.35  ## 마루보다 앞으로 말린 몫 (키의), wave_front.gdshader와 같다
const FAN_LIP := 0.1  ## 부채꼴: 솟은 키가 화면 위로 가니 발치가 판정 끝에 닿는다
const ACROSS := 60
const DEEP := 11


## 부채꼴 한 번: at에서 aim 쪽으로 radius까지. host = 몸 아래 칸 (UnderBody: 거인 발밑 그늘 위, 몸 아래).
static func burst(host: Node, data: WaveFrontData, at: Vector2, aim: Vector2, radius: float) -> WaveFront:
	if host == null or data == null or GameTime.clock.is_valid():
		return null
	var v := WaveFront.new()
	v.area = Rect2(at - Vector2.ONE * (radius + data.height), Vector2.ONE * (radius + data.height) * 2.0)
	v.setup(data, PilsalRange.Kind.HALF, at, aim if aim != Vector2.ZERO else Vector2.DOWN, radius + EDGE, 0.0, 0.0, FAR)
	host.add_child(v)
	v.global_position = Vector2.ZERO
	if v.dir.y < -0.2:  # 화면 뒤쪽으로 치면 물방울도 몸 뒤에 (몸 앞을 가로지르지 않게)
		for n in v.get_children():
			(n as CanvasItem).z_as_relative = true
			(n as CanvasItem).z_index = 0
	v.strike()
	return v


## 물마루가 멈추는 자리 (가운데에서 px): 말린 입술까지 판정 안.
func reach() -> float:
	var a := d as WaveFrontData
	return exit - EDGE - a.height * (FAN_LIP if a.fan_degrees > 0.0 else LIP)


func _lay() -> void:
	var a := d as WaveFrontData
	put(center, 0.0, a.height, 0.0, Color(1, 1, 1, 1))
	for i in a.drops:
		var s := (i + VfxRng.range_f(0.1, 0.9)) / a.drops
		put(center, VfxRng.range_f(0.0, 0.16), a.height * VfxRng.range_f(0.5, 1.0), VfxRng.range_f(-0.5, 0.5), Color(1.0, s, VfxRng.f(), 0.0))


## 물결은 한 장, 물방울은 작은 띠들: 따로 그려 헛도는 꼭짓점이 없게 (그리기 둘 그대로).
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
	m.set_shader_parameter("travel", Vector3(a.from_px, maxf(reach(), a.from_px + 1.0), a.speed))
	m.set_shader_parameter("limit", exit - EDGE)
	m.set_shader_parameter("rough", a.rough)
	m.set_shader_parameter("lead", a.lead)
	m.set_shader_parameter("trail", a.trail)
	m.set_shader_parameter("half_fan", deg_to_rad(a.fan_degrees * 0.5))
	var far := 0.0  # 가운데에서 가장 먼 구석까지: 영웅이 화면 가에 있어도 물마루가 끊겨 보이지 않게
	for c: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
		far = maxf(far, c.distance_to(center))
	m.set_shader_parameter("half_len", far)
