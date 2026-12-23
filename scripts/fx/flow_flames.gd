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


func _process(delta: float) -> void:
	_t += delta
	(material as ShaderMaterial).set_shader_parameter("t", _t)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var up := Vector2(0, -data.height * 1.55)
	var down := Vector2(0, data.height * 0.25)
	for i in data.rows.size():
		var e := ends(_r, data.rows[i], _turn)
		var c := Color(fposmod(0.21 + i * 0.37, 1.0), e[0].distance_to(e[1]) / _r / 4.0, 0, 1)
		pts.append_array([e[0] + up, e[1] + up, e[1] + down, e[0] + up, e[1] + down, e[0] + down])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
		for j in 6:
			cols.append(c)
	if pts.size() >= 3:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pts.size())), pts, cols, uvs)
