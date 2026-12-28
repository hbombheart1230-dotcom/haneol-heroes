class_name FlowFlames
extends Node2D
## 땅 위 낮은 불길 (12-23, FlowFlamesData): 판정 원의 현 몇 줄에서 불이 위로 날름거린다. 그림 없음, 줄기 모두 그리기 한 번, 몸 아래.

const SHADER := preload("res://shaders/flow_flames.gdshader")

var data: FlowFlamesData
var _r := 100.0
var _turn := 0.0
var _t := 0.0


static func light(parent: Node, d: FlowFlamesData, radius: float, seconds: float) -> FlowFlames:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var fx := FlowFlames.new()
	fx.data = d
	fx._r = radius
	fx._turn = VfxRng.range_f(-8.0, 8.0)
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("life", seconds)
	for k: String in ["rise", "fade", "speed", "glow_a"]:
		m.set_shader_parameter(k, d.get(k))
	fx.material = m
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	return fx


## 불줄기의 두 끝 (순수, 시험용): 가운데 = 원점.
static func ends(radius: float, row: Vector2, turn: float = 0.0) -> PackedVector2Array:
	var a := deg_to_rad(row.y + turn)
	var y := row.x * radius
	var half := sqrt(maxf(radius * radius - y * y, 0.0))
	return PackedVector2Array([Vector2(-half, y).rotated(a), Vector2(half, y).rotated(a)])


## 흩어진 짧은 불들 (순수, 시험용): [왼끝, 오른끝, 키 배] — 가운데 = 원점, 모두 판정 원 안, 뒤(위)에서 앞(아래) 차례.
static func scatter(radius: float, n: int, turn: float = 0.0) -> Array[Array]:
	var out: Array[Array] = []
	for i in n:
		var odd := Vector3(fposmod(sin(i * 12.99 + turn) * 437.58, 1.0), fposmod(sin(i * 78.23 + turn) * 143.76, 1.0), fposmod(sin(i * 39.43 + turn) * 271.32, 1.0))
		var at := Vector2.from_angle(i * 2.4 + deg_to_rad(turn) + (odd.x - 0.5) * 0.4) * radius * (sqrt((i + 0.5) / n) * 0.98)
		var tilt := deg_to_rad(lerpf(-24.0, 24.0, odd.y))
		var half := Vector2.from_angle(tilt) * radius * lerpf(0.12, 0.25, odd.z)
		out.append([(at - half).limit_length(radius), (at + half).limit_length(radius), lerpf(0.65, 1.15, odd.x)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y + a[1].y < b[0].y + b[1].y)
	return out


func _process(delta: float) -> void:
	_t += delta
	(material as ShaderMaterial).set_shader_parameter("t", _t)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var lines: Array[Array] = scatter(_r, data.spots, _turn) if data.spots > 0 else []
	if data.spots <= 0:
		for row in data.rows:
			var two := ends(_r, row, _turn)
			lines.append([two[0], two[1], 1.0])
	for i in lines.size():
		var e: Array[Vector2] = [lines[i][0], lines[i][1]]
		var up := Vector2(0, -data.height * 1.55 * float(lines[i][2]))
		var down := Vector2(0, data.height * 0.25)
		var c := Color(fposmod(0.21 + i * 0.37, 1.0), e[0].distance_to(e[1]) / _r / 4.0, 0, 1)
		pts.append_array([e[0] + up, e[1] + up, e[1] + down, e[0] + up, e[1] + down, e[0] + down])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
		for j in 6:
			cols.append(c)
	if pts.size() >= 3:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pts.size())), pts, cols, uvs)
