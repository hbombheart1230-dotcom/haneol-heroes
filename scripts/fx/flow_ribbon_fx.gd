class_name FlowRibbonFx
extends Node2D
## 그림 없이 그리는 쓸기 (12-23, FlowRibbonData): 판정 부채의 바깥 끝을 따라 도는 띠 그물 하나 + 잡음 셰이더. 바깥 끝 = 판정 끝, 몸 아래, 그리기 한 번.
## 시간은 게임 시간이라 멈춤·느려짐을 같이 탄다. 난수는 VfxRng (씨 하나).

const SHADER := preload("res://shaders/flow_ribbon.gdshader")
const SEGS := 40

var data: FlowRibbonData
var _r := 100.0
var _half := 1.0
var _side := 1.0
var _w := 60.0
var _t := 0.0
## 곧은 띠 (strip): 길이 px, 0 = 부채.
var _len := 0.0
## 머무는 초를 따로 (불길 바닥 = 장판이 남는 동안), 0 = 자료대로.
var _hold := 0.0
var _flow := 0.0


## 부채꼴 (EnemyAttackData CONE): origin = 몸, aim = 겨눈 쪽, side = 쓸고 가는 쪽(±1).
static func cone(parent: Node, d: FlowRibbonData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float) -> FlowRibbonFx:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var fx := FlowRibbonFx.new()
	fx.data = d
	fx._r = radius
	fx._half = deg_to_rad(deg) * 0.5
	fx._side = side
	fx._w = minf(radius * d.thick, d.thick_max)
	fx.rotation = aim.angle()
	fx._dress(parent, origin, radius * fx._half * 2.0)
	return fx


## 곧은 띠: from → 끝, 폭은 자료의 thick_max. hold > 0이면 그만큼 머문다.
static func strip(parent: Node, d: FlowRibbonData, from: Vector2, aim: Vector2, length: float, hold: float = 0.0) -> FlowRibbonFx:
	if parent == null or d == null or d.palette == null or length <= 1.0:
		return null
	var fx := FlowRibbonFx.new()
	fx.data = d
	fx._len = length
	fx._w = d.thick_max
	fx._hold = hold
	fx._side = 1.0 if VfxRng.f() < 0.5 else -1.0
	fx.rotation = aim.angle()
	fx._dress(parent, from, length)
	return fx


func _dress(parent: Node, at_pos: Vector2, length: float) -> void:
	var d := data
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("aspect", length / _w)
	for k: String in ["hair_k", "tongue_k", "gap_k", "ink_k", "glow_k"]:
		m.set_shader_parameter(k, d.get(k))
	material = m
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(self)
	global_position = at_pos
	_step()


## 그 순간의 값 (순수, 시험용): x 끝이 간 몫, y 삭은 몫, z 식은 몫.
static func at_time(d: FlowRibbonData, t: float, stay: float = 0.0) -> Vector3:
	return Vector3(lerpf(d.start_k, 1.0, StrokeReveal.ease_out(clampf(t / maxf(d.draw, 0.001), 0.0, 1.0))),
		clampf((t - d.draw - maxf(d.hold, stay)) / maxf(d.dry, 0.001), 0.0, 1.0), clampf((t - d.draw) / 0.3, 0.0, 1.0))


## 띠 그물의 점 (순수, 시험용): 길 s (0~1), 폭 v (0 안 ~ 1 밖).
func at(s: float, v: float) -> Vector2:
	if _len > 0.0:
		return Vector2(_len * s, _w * (v - 0.5) * _side)
	return Vector2.from_angle(_side * lerpf(-_half, _half, s)) * (_r - _w * (1.0 - v))


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life() + maxf(_hold - data.hold, 0.0):
		queue_free()
		return
	_flow += delta * data.flow_speed * (1.0 - 0.6 * at_time(data, _t, _hold).y)  # 쌓는다: 곱하면 삭을 때 결이 거꾸로 흐른다
	_step()


func _step() -> void:
	var k := at_time(data, _t, _hold)
	var m := material as ShaderMaterial
	m.set_shader_parameter("head", k.x)
	m.set_shader_parameter("burn", k.y)
	m.set_shader_parameter("cooled", k.z)
	m.set_shader_parameter("flow", _flow)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var s := float(i) / SEGS
		for v: float in [0.0, 1.0]:
			pts.append(at(s, v))
			uvs.append(Vector2(s, v))
			cols.append(Color.WHITE)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
