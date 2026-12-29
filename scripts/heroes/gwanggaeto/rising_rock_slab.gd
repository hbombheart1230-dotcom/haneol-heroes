class_name RisingRockSlab
extends Node2D
## 솟는 바위의 몸 (33): RisingRockMesh의 그물에 뇌진격 구덩이의 먹결. 36의 그림 그대로다 (사용자 12-29 "바위솟음은 전이 낫다"). 그리기 하나, 그림뿐.

const SHADER := preload("res://shaders/gw_rising_rock.gdshader")
const ROCK := preload("res://assets/vfx/gw/quake_slam_center.png")
const TOP := 240.0     ## 색에 담는 높이의 끝 (셰이더의 TOP)

var life := BrokenGround.DOWN_AT + 0.3
var _t := 0.0
var _mat: ShaderMaterial


static func stone(p_mesh: ArrayMesh, fx: Node, at: Vector2) -> RisingRockSlab:
	var g := RisingRockSlab.new()
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	g._mat.set_shader_parameter("seed", VfxRng.f())
	g._mat.set_shader_parameter("rock_tex", ROCK)
	var m := MeshInstance2D.new()
	m.mesh = p_mesh
	m.material = g._mat
	g.add_child(m)
	if fx and fx.is_inside_tree():
		GwFloorLook.dress(g._mat, fx, at)
	return g


## 솟고 떨어지는 때 (up_time · fall_at · down_time).
func set_time(key: StringName, sec: float) -> void:
	_mat.set_shader_parameter(key, sec)


## 판 시작 예열 (GwStorm.warm이 부른다).
static func warm(parent: Node) -> void:
	var g := stone(RisingRockMesh.mesh(RisingRockMesh.around(60.0, 40.0, 1.0, 0)), null, Vector2.ZERO)
	g._t = 0.1
	parent.add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= life:
		queue_free()
