class_name ConstellationSeam
extends Node2D
## 성좌진 남는 별자리의 그림 (30, 사용자 12-25 고름. 굵은 붓 획을 겹쳐 두던 것은 끝에 나무줄기로 보였다):
## 길의 땅이 갈라져 검은 먹선이 되고, 고동마다 틈에서 금빛이 터져 맞는 폭까지 번졌다 꺼지고, 끝에는 바깥부터 아물며 별가루 몇 점만 남는다 (star_plate).
## 별자리 하나 = 노드 하나 = 그리기 한 번, 꼭짓점은 처음 한 번. 판정은 읽기만, 난수는 VfxRng.

const SHADER := preload("res://shaders/star_plate.gdshader")
const BRUSH := preload("res://assets/vfx/brush_line.png")  ## 먹선의 붓 획 (있는 그림)
const CAP := 24  ## 셰이더의 CAP과 같게 (점 수)
const MARGIN := 0.55  ## 네모가 맞는 반 폭보다 넓은 몫 (뜨는 별가루까지)
const HEAL := 0.2  ## 먹선이 아무는 초: 남아 있으면 나뭇가지로 보인다 (사용자 12-25)
const DUST := 0.85  ## 별가루가 사는 초 (아물기 시작할 때부터)

var width := 0.0  ## 맞는 폭 (적 몸까지)
var whole := false  ## 완성: 금이 줄 전체로 끊김 없이 이어지고 가운데 금이 굵다
var shutting := false
var _pts := PackedVector2Array()
var _age := 0.0
var _beat := 9.0
var _shut_t := 0.0
var _shut_len := 0.4
var _life := 1.0
var _way := Vector2.RIGHT  ## 별자리가 뻗은 쪽
var _box := Rect2()  ## 그쪽으로 돌려 잰 감싸는 네모


## 별자리가 다 박혔다: 길이 갈라진다. hold = 남아 싸우는 초 (close가 안 와도 그 뒤 스스로 아문다).
static func open(fx: Node, pts: PackedVector2Array, p_width: float, hold: float, p_whole := false) -> ConstellationSeam:
	if fx == null or not fx.is_inside_tree():
		return null
	var s := ConstellationSeam.new()
	s.width = p_width
	s.whole = p_whole
	s._life = hold + 0.1
	s._pts = _clean(pts)
	if s._pts.size() < 2:
		s.free()
		return null
	fx.add_child(s)
	return s


## 한 번에 다 갈라진다 (36): 가장 센 끝 타와 같은 틀에 끝까지 벌어져 있게. 꼴과 빛이 식는 것은 그대로.
func snap() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("run", 0.001)
	m.set_shader_parameter("grow", 0.001)
	_age = maxf(_age, 0.004)
	_look()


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
	m.set_shader_parameter("brush_tex", BRUSH)
	var all := _pts.duplicate()
	all.resize(CAP)
	m.set_shader_parameter("pts", all)
	m.set_shader_parameter("count", _pts.size())
	m.set_shader_parameter("half_px", width * 0.5)
	m.set_shader_parameter("dust_life", DUST)
	m.set_shader_parameter("whole", 1.0 if whole else 0.0)
	m.set_shader_parameter("seed", VfxRng.f())
	_way = _far_point().normalized()
	for p in _pts:
		_box = _box.expand(Vector2(p.dot(_way), p.dot(_way.orthogonal())))
	m.set_shader_parameter("way", _way)
	m.set_shader_parameter("span", Vector2(_box.position.x, _box.end.x))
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


## 먹금을 가늘게 (k 0 → 1: 이 위에 글자가 찍힌다), 다 찍히면 걷는다 (gone 0 → 1).
func calm(k: float, gone := 0.0) -> void:
	(material as ShaderMaterial).set_shader_parameter("calm", k)
	(material as ShaderMaterial).set_shader_parameter("clear", gone)


## 끝: fade초 안에 틈이 아물며 판과 함께 사라진다.
func close(fade: float) -> void:
	if shutting:
		return
	shutting = true
	_shut_len = clampf(fade, 0.05, HEAL)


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


## 별자리를 감싸는 네모 하나 (뻗은 쪽으로 돌린 것).
func _draw() -> void:
	var b := _box.grow(width * 0.5 * (1.0 + MARGIN))
	var side := _way.orthogonal()
	var at := PackedVector2Array()
	for c: Vector2 in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
		at.append(_way * c.x + side * c.y)
	draw_polygon(at, PackedColorArray([Color.WHITE]), at)
