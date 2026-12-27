class_name FlowTongue
extends Node2D
## 무엇에 붙은 불길 한 줄 (12-24): 두 점 a → b를 밑줄로 삼아 위로 날름거린다 (칼날·맞은 영웅). FlowFlames와 같은 셰이더, 그리기 한 번.
## 네모는 한 번만 그리고, 움직임은 이 마디의 변환으로만 (매 틀 다시 그리지 않는다).

var mat: ShaderMaterial
var _t := 0.0
var _look := 0.3  # 밑줄 길이 ÷ 불 높이 (불혀 굵기가 몸 크기와 맞게)
var _life := 1.0
## 혀의 굵기 (1 = 예전 그대로, 작을수록 굵은 혀 몇 가닥).
var fine := 1.0


static func make(host: Node, pal: FlowPaletteData, seconds: float, quick: float = 0.12) -> FlowTongue:
	if host == null or pal == null:
		return null
	var f := FlowTongue.new()
	f._life = seconds
	f.mat = pal.material(FlowFlames.SHADER)
	f.mat.set_shader_parameter("life", seconds)
	f.mat.set_shader_parameter("rise", quick)
	f.mat.set_shader_parameter("fade", minf(0.3, seconds * 0.4))
	f.mat.set_shader_parameter("speed", 1.5)
	f.mat.set_shader_parameter("glow_a", 0.3)
	f.material = f.mat
	host.add_child(f)
	return f


## 밑줄 a → b (부모 자리), 불 높이 h. 누운 줄이든 선 줄이든 불은 위쪽으로 선다.
func lay(a: Vector2, b: Vector2, h: float) -> void:
	transform = frame_of(a, b, h)
	var look := a.distance_to(b) / maxf(h, 1.0)
	if absf(look - _look) > 0.2:
		_look = look
		queue_redraw()


## 순수: UV (0~1, 1 = 밑줄) → 부모 자리.
static func frame_of(a: Vector2, b: Vector2, h: float) -> Transform2D:
	var along := b - a
	var n := along.normalized().orthogonal()
	if n.y > 0.0:
		n = -n
	var up := (n + Vector2(0, -0.5)).normalized() * h
	return Transform2D(along, -up, a + up)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	mat.set_shader_parameter("t", _t)


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(1, 1.16), Vector2(0, 1.16)]), Color(0.3, clampf(_look * 0.16 * fine, 0.04, 0.9), 0, 1),
		PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]))
