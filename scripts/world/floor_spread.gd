class_name FloorSpread
extends Node2D
## 바닥이 먹 번지듯 바뀐다 (적장 사냥에서 난이도가 오를 때, 메인 12-27): 새 바닥이 영웅 자리에서 먹빛 가장자리로 번져 나와 옛 바닥을 덮는다.
## 싸움은 멈추지 않고, 막는 것·걷는 땅·소품 자리는 그대로다. 번지는 동안만 지도가 한 겹 더 그려지고, 끝나면 이 노드는 사라진다.

const SHADER := preload("res://shaders/floor_spread.gdshader")

var arena: Arena
var theme: StageTheme
var secs := 0.6
var _t := 0.0
var _layer: Arena.MapLayer
var _mat: ShaderMaterial
var _reach := 1.0
var _lit := false


## at에서 번지기 시작. 이미 번지는 중이면 그것을 끝내고 새로.
static func begin(a: Arena, t: StageTheme, at: Vector2, seconds: float) -> FloorSpread:
	var old := a.get_node_or_null(^"FloorSpread") as FloorSpread
	if old:
		old.finish()
	var s := FloorSpread.new()
	s.name = "FloorSpread"
	s.arena = a
	s.theme = t
	s.secs = maxf(seconds, 0.01)
	s.process_mode = Node.PROCESS_MODE_PAUSABLE
	a.add_child(s)
	a.move_child(s, (a.fringe if a.fringe else a.edge).get_index())  # 지도 바로 위, 지도 끝 한지·빛·소품·적 아래
	s._setup(at)
	return s


## 셰이더를 미리 한 번 그린다 (패를 고르는 동안): 아직 안 번진 새 바닥.
static func warm(a: Arena, t: StageTheme) -> void:
	var now := StageLook.now  # 색 보정을 입히면 물건 물들임 값도 바뀐다: 아직은 옛 바닥
	var s := begin(a, t, Vector2.ZERO, 1.0)
	StageLook.now = now
	s.name = "FloorSpreadWarm"
	s.set_process(false)
	a.get_tree().create_timer(0.2, true, false, true).timeout.connect(s.queue_free)


func _setup(at: Vector2) -> void:
	_layer = Arena.MapLayer.new()
	_layer.use_parent_material = false
	add_child(_layer)
	arena.dress(_layer, theme)
	var graded := _layer.material as ShaderMaterial
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	if graded:
		for u: Dictionary in graded.shader.get_shader_uniform_list():
			_mat.set_shader_parameter(u.name, graded.get_shader_parameter(u.name))
	_mat.set_shader_parameter("graded", graded != null)
	_mat.set_shader_parameter("noise_tex", (arena.material as ShaderMaterial).get_shader_parameter("noise_tex") if arena.material else null)
	_mat.set_shader_parameter("rect_at", _layer.rect.position)
	_mat.set_shader_parameter("tile_px", _layer.tile_px)
	_mat.set_shader_parameter("from_at", at)
	_mat.set_shader_parameter("reach_px", 0.0)
	_layer.material = _mat
	var view := get_viewport_rect().size * 0.5
	var cam := get_viewport().get_camera_2d()
	_reach = (view / (cam.zoom if cam else Vector2.ONE)).length() * 1.5 + 420.0  # 영웅이 화면 끝에 있어도 화면을 다 덮게


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / secs, 0.0, 1.0)
	_mat.set_shader_parameter("reach_px", _reach * (1.0 - pow(1.0 - k, 1.6)))
	if k >= 0.5 and not _lit:
		_lit = true
		arena.relight(theme)
	var glow := absf(k * 2.0 - 1.0)  # 옛 빛은 지고 새 빛이 뜬다
	arena.lights.modulate.a = glow
	if k >= 1.0:
		finish()


## 새 바닥을 전장의 것으로 굳히고 사라진다.
func finish() -> void:
	if is_queued_for_deletion():
		return
	set_process(false)
	if not _lit:
		arena.relight(theme)
	arena.lights.modulate.a = 1.0
	arena.refloor(theme)
	name = "FloorSpreadDone"
	queue_free()
