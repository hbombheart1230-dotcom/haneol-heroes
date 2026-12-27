class_name LaneCurrentFx
extends Node2D
## 줄을 따라 쏟아지는 물살 (울돌목 조류, 33): 소용돌이(EventArt)와 같은 물빛·거품 붓이 옆으로 달린다. 예고(붉은 띠)는 그대로, 친 순간 줄이 물로 찼다가
## 뒤쪽 끝부터 빠진다. 보이는 폭 = 맞는 폭 (둘레만 바깥 10px, 안 14px 들쭉날쭉). LaneStrike의 아이라 바닥 층 — 몸과 적의 예고 아래. 그리기 한 번.

const SHADER := preload("res://shaders/lane_current.gdshader")
const OUT := 12.0
const LIFE := 1.1
const SPEED := 780.0  ## 물이 달리는 빠르기 px/s

var _age := 0.0
var _quad := Rect2()


## row = 줄 (y, 왼쪽 끝, 오른쪽 끝), half = 맞는 폭의 절반.
static func play(lane: Node2D, pal: FlowPaletteData, row: Vector3, half: float) -> LaneCurrentFx:
	if pal == null or GameTime.clock.is_valid() or not lane.is_inside_tree() or row.z - row.y <= 1.0:
		return null
	var n := LaneCurrentFx.new()
	var size := Vector2((row.z - row.y) * 0.5, half)
	n._quad = Rect2(-size.x, -half - OUT, size.x * 2.0, (half + OUT) * 2.0)
	n.material = pal.material(SHADER)
	(n.material as ShaderMaterial).set_shader_parameter("half_px", size)
	lane.add_child(n)
	n.position = Vector2((row.y + row.z) * 0.5, row.x)
	n._show()
	return n


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_show()


func _show() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("run", _age * SPEED)
	m.set_shader_parameter("gone", smoothstep(0.42, 1.0, _age / LIFE))


func _draw() -> void:
	var r := _quad
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), InkBatch.quad_run(1), pts, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), pts)
