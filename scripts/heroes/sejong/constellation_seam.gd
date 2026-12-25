class_name ConstellationSeam
extends Node2D
## 성좌진 남는 별자리의 새 안 (30, 견줌 판만: ConstellationHoldLook.seam, 기본 끔): 굵은 붓 획을 겹쳐 두는 대신
## 땅이 들쭉날쭉한 흙 조각으로 갈라져 그 틈으로 별빛이 새고, 고동마다 판의 가장자리까지 빛이 번지고, 끝에는 아물며 별가루 몇 점만 남는다 (star_plate).
## 별자리 하나 = 노드 하나 = 그리기 한 번, 꼭짓점은 처음 한 번. 판정은 읽기만, 난수는 VfxRng.

const SHADER := preload("res://shaders/star_plate.gdshader")
const CAP := 24  ## 셰이더의 CAP과 같게 (점 수)
const MARGIN := 8.0
const DUST := 0.85  ## 별가루가 사는 초 (아물기 시작할 때부터)

var width := 0.0  ## 맞는 폭 (적 몸까지)
var shutting := false
var _pts := PackedVector2Array()
var _age := 0.0
var _beat := 9.0
var _shut_t := 0.0
var _shut_len := 0.4
var _life := 1.0


## 별자리가 다 박혔다: 길이 갈라진다. hold = 남아 싸우는 초 (close가 안 와도 그 뒤 스스로 아문다).
static func open(fx: Node, pts: PackedVector2Array, p_width: float, hold: float) -> ConstellationSeam:
	if fx == null or not fx.is_inside_tree():
		return null
	var s := ConstellationSeam.new()
	s.width = p_width
	s._life = hold + 0.1
	s._pts = _clean(pts)
	if s._pts.size() < 2:
		s.free()
		return null
	fx.add_child(s)
	return s


## 겹친 점은 빼고 첫 점에서의 자리로 (맨 앞 = 0). 넘치는 점은 버린다.
static func _clean(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2.ZERO])
	for i in range(1, pts.size()):
		var p := pts[i] - pts[0]
		if out.size() < CAP and p.distance_to(out[-1]) >= 8.0:
			out.append(p)
	return out if pts.size() > 1 else PackedVector2Array()


func _ready() -> void:
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance and Feedback.instance.feel else 0
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	var all := _pts.duplicate()
	all.resize(CAP)
	m.set_shader_parameter("pts", all)
	m.set_shader_parameter("count", _pts.size())
	m.set_shader_parameter("half_px", width * 0.5)
	m.set_shader_parameter("dust_life", DUST)
	m.set_shader_parameter("seed", VfxRng.f())
	var way := _far_point().normalized()
	var span := Vector2.ZERO
	for p in _pts:
		span = Vector2(minf(span.x, p.dot(way)), maxf(span.y, p.dot(way)))
	m.set_shader_parameter("way", way)
	m.set_shader_parameter("span", span)
	material = m
	_look()


## 첫 점에서 가장 먼 점 (별자리가 뻗은 쪽).
func _far_point() -> Vector2:
	var best := Vector2.RIGHT
	for p in _pts:
		if p.length_squared() > best.length_squared():
			best = p
	return best


## 고동 한 번: 빛이 판의 가장자리까지 번진다. k = 세기 (처음 1 → 끝 0: 고동마다 조금 약해진다).
func pulse(k: float) -> void:
	_beat = 0.0
	(material as ShaderMaterial).set_shader_parameter("beat_k", lerpf(0.7, 1.0, k))


## 끝: fade초 안에 틈이 아물며 판과 함께 사라진다.
func close(fade: float) -> void:
	if shutting:
		return
	shutting = true
	_shut_len = maxf(fade, 0.05)


func _process(delta: float) -> void:
	_age += delta
	_beat += delta
	if shutting:
		_shut_t += delta
		if _shut_t >= maxf(_shut_len, DUST):
			queue_free()
	elif _age > _life:
		close(_shut_len)
	_look()


func _look() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", _age)
	m.set_shader_parameter("beat", _beat)
	m.set_shader_parameter("shut", clampf(_shut_t / _shut_len, 0.0, 1.0))
	m.set_shader_parameter("dust_age", _shut_t if shutting else -1.0)


## 마디마다 네모 하나 (맞는 폭 + 별가루가 뜨는 만큼), 한 번에 그린다.
func _draw() -> void:
	var at := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var h := width * 0.5 + MARGIN
	for i in range(1, _pts.size()):
		var d := (_pts[i] - _pts[i - 1]).normalized() * h
		var n := d.orthogonal()
		var b := at.size()
		at.append_array([_pts[i - 1] - d - n, _pts[i] + d - n, _pts[i] + d + n, _pts[i - 1] - d + n])
		var c := Color((i - 0.5) / 32.0, 0.0, 0.0)
		cols.append_array([c, c, c, c])
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, at, cols, at)
