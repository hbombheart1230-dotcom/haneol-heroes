class_name LaneCurrentFx
extends Node2D
## 줄을 따라 쏟아지는 물살 (울돌목 조류, 33): 소용돌이(EventArt)와 같은 물빛·거품 붓이 옆으로 달린다. 예고(붉은 띠)는 그대로, 친 순간 줄이 물로 찼다가
## 곧 꼬리가 흐르는 쪽으로 화면을 가로질러 빠져나간다 (판정은 친 순간 한 번뿐이라 물이 남아 벽처럼 보이지 않게). 앞머리 물마루는 치기 RUN초 앞에 화면을 가로질러 온다. 보이는 폭 = 맞는 폭 (둘레만 바깥 12px, 안 26px 물결 따라 들쭉날쭉; 물마루만 더 튄다). LaneStrike의 아이라 바닥 층 — 몸과 적의 예고 아래. 그리기 한 번.

const SHADER := preload("res://shaders/lane_current.gdshader")
const OUT := 46.0  ## 물마루가 튀는 자리까지의 그림 네모
const LIFE := 0.6
const FULL := 0.1  ## 친 뒤 줄이 가득 찬 초 — 그 뒤 꼬리가 빠진다
const RUN := 0.16  ## 물마루가 화면을 건너는 초 (길면 물이 다 지나간 뒤에 맞는 것처럼 보인다)
const TAPER := 260.0  ## 꼬리가 가늘어지는 길이 px (lane_current.gdshader와 같은 값)
const SPEED := 780.0  ## 물이 달리는 빠르기 px/s

var _age := 0.0
var _left := 0.0  # 치기까지 남은 초 (0 = 쳤다)
var _free := false
var _span := Vector2.ZERO  # 물마루가 지나는 화면 (줄 가운데에서 px)
var _quad := Rect2()


## row = 줄 (y, 왼쪽 끝, 오른쪽 끝), half = 맞는 폭의 절반.
static func play(lane: Node2D, pal: FlowPaletteData, row: Vector3, half: float, view := Rect2()) -> LaneCurrentFx:
	if pal == null or GameTime.clock.is_valid() or not lane.is_inside_tree() or row.z - row.y <= 1.0:
		return null
	var n := LaneCurrentFx.new()
	var size := Vector2((row.z - row.y) * 0.5, half)
	n._quad = Rect2(-size.x, -half - OUT, size.x * 2.0, (half + OUT) * 2.0)
	n.material = pal.material(SHADER)
	(n.material as ShaderMaterial).set_shader_parameter("half_px", size)
	var mid := (row.y + row.z) * 0.5
	n._span = Vector2(maxf(view.position.x - mid, -size.x), minf(view.end.x - mid, size.x)) if view.has_area() else Vector2(-size.x, size.x)
	lane.add_child(n)
	n.position = Vector2((row.y + row.z) * 0.5, row.x)
	n._show()
	return n


## 아직 오는 중: 치기까지 left초.
func come(left: float) -> void:
	_left = left
	_show()


## 쳤다: 줄이 다 찼다.
func release() -> void:
	_left = 0.0
	_free = true
	_show()


func _process(delta: float) -> void:
	if not _free:  # 아직 예고 (LaneStrike가 come으로 민다)
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_show()


func _show() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("run", (_age - _left) * SPEED)
	m.set_shader_parameter("head", lerpf(_span.y + 60.0, _span.x - 60.0, _left / RUN) + _age * 4000.0)
	m.set_shader_parameter("tail", lerpf(_span.x - TAPER, _span.y + 60.0, ease(clampf((_age - FULL) / (LIFE - FULL), 0.0, 1.0), 1.4)) if _age > FULL else -99999.0)


func _draw() -> void:
	var r := _quad
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), InkBatch.quad_run(1), pts, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), pts)
