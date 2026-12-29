class_name FlowRibbonFx
extends Node2D
## 그림 없이 그리는 쓸기 (12-23, FlowRibbonData): 판정 부채의 바깥 끝을 따라 도는 띠 그물 하나 + 잡음 셰이더. 바깥 끝 = 판정 끝, 몸 아래, 그리기 한 번.
## 시간은 게임 시간이라 멈춤·느려짐을 같이 탄다. 난수는 VfxRng (씨 하나).

const SHADER := preload("res://shaders/flow_ribbon.gdshader")
const SEGS := 40
## 판정 밖 가루가 옆으로 번지는 몫 (길의).
const HALO_S := 0.42
const AGAIN_THICK := 0.3  ## 한 번 더 그리는 물살의 깊이 (본 획의 몫)

var data: FlowRibbonData
var _r := 100.0
var _half := 1.0
var _side := 1.0
var _w := 60.0
var _t := 0.0


## 부채꼴 (EnemyAttackData CONE): origin = 몸, aim = 겨눈 쪽, side = 쓸고 가는 쪽(±1).
static func cone(parent: Node, d: FlowRibbonData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float, tier: int = 0) -> FlowRibbonFx:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var fx := FlowRibbonFx.new()
	fx.data = d
	fx._r = radius
	fx._half = deg_to_rad(deg) * 0.5
	fx._side = side
	fx._w = radius * d.thick
	fx.rotation = aim.angle()
	fx._dress(parent, origin, radius * fx._half * 2.0)
	var w := FxWeightData.data()
	if w.again(tier) > 0:  # 4단계: 같은 물살이 바깥에 가늘게 한 번 더
		var out_r := radius * w.again_radius
		var more := FlowRibbonFx.new()
		more.data = d
		more._r = out_r
		more._half = fx._half
		more._side = side
		more._w = fx._w * AGAIN_THICK
		more.rotation = fx.rotation
		more._dress(parent, origin, out_r * fx._half * 2.0)
	if d.piece:  # 부딪치는 순간의 무게 (조각 하나, 띠 위)
		var p := FlowPieceFx.make(d.piece, d.palette, radius)
		p.position = fx.at(d.piece.at.x, d.piece.at.y)
		p.rotation = p.position.angle() - PI * 0.5  # 그림의 아래 = 바깥
		fx.add_child(p)
	if d.debris:  # 무기가 멈추는 끝: 가던 쪽과 안쪽 사이로 튄다
		var out := fx.at(0.96, 0.5).normalized().rotated(fx.rotation)
		var s := FlowShards.make(d.debris, out.orthogonal() * -side - out * 0.8, radius * 0.42)
		s.position = fx.at(0.94, 0.62)
		s.rotation = -fx.rotation
		s.wait = 0.09
		fx.add_child(s)
	return fx


func _dress(parent: Node, at_pos: Vector2, length: float) -> void:
	var d := data
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("aspect", length / _w)
	for k: String in ["hair_k", "cover", "glow_k", "dark", "ink_k", "powder_k", "trace_a", "uneven", "thick"]:
		m.set_shader_parameter(k, d.get(k))
	m.set_shader_parameter("halo", Vector2(HALO_S, d.halo / d.thick))
	material = m
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(self)
	global_position = at_pos
	_step()


## 그 순간의 값 (순수, 시험용): x 끝이 간 몫 (확 나가 눌러앉음), y 삭은 몫, z 남은 결이 마른 몫, w 결이 흐른 길이.
static func at_time(d: FlowRibbonData, t: float) -> Vector4:
	var go := (1.0 - exp(-t / d.settle)) / (1.0 - exp(-d.draw / d.settle)) if t < d.draw else 1.0
	var after := t - d.draw * 0.85 - d.hold
	return Vector4(lerpf(d.start_k, 1.0, go), clampf(after / maxf(d.dry, 0.001), 0.0, 1.0), clampf(after / maxf(d.trace, 0.001), 0.0, 1.0),
		d.flow_speed * (0.16 * (1.0 - exp(-t / 0.06)) + t * 0.55))


## 띠 그물의 점 (순수, 시험용): 길 s (0~1), 폭 v (0 안 ~ 1 밖).
func at(s: float, v: float) -> Vector2:
	return Vector2.from_angle(_side * lerpf(-_half, _half, s)) * (_r - _w * (1.0 - v))


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	_step()


func _step() -> void:
	var k := at_time(data, _t)
	var m := material as ShaderMaterial
	m.set_shader_parameter("head", k.x)
	m.set_shader_parameter("burn", k.y)
	m.set_shader_parameter("trace_t", k.z)
	m.set_shader_parameter("flow", k.w)
	m.set_shader_parameter("age", _t)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var s := float(i) / SEGS
		if data.halo > 0.0:
			s = lerpf(-HALO_S, 1.0 + HALO_S, s)
		for v: float in [0.0, 1.0 + data.halo / data.thick]:
			pts.append(at(s, v))
			uvs.append(Vector2(s, v))
			cols.append(Color.WHITE)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
