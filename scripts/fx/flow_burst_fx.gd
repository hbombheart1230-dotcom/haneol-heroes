class_name FlowBurstFx
extends Node2D
## 그림 없이 그리는 터짐 (12-23, FlowBurstData): 네모 한 장 + 잡음 셰이더 (그늘·연기·불을 한 번에). 조각은 FlowShards가 따로 그린다.
## 보이는 끝 = 판정 끝, 몸 아래, 게임 시간. 난수는 VfxRng.

const SHADER := preload("res://shaders/flow_burst.gdshader")

var data: FlowBurstData
var _r := 100.0
var _t := 0.0


## at = 터지는 가운데, aim = 던져진 쪽, radius = 판정 끝. spots = 조각만 함께 튀는 자리들 (at에서 px, FlowShards.make).
static func play(parent: Node, d: FlowBurstData, at: Vector2, aim: Vector2, radius: float, spots: PackedVector2Array = [Vector2.ZERO]) -> FlowBurstFx:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var fx := FlowBurstFx.new()
	fx.data = d
	fx._r = radius
	if d.fire:
		fx.material = _fire(d, aim)
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = at
	if d.piece:
		fx.add_child(FlowPieceFx.make(d.piece, d.palette, radius))
	fx.add_child(FlowShards.make(d, aim, radius, spots))
	return fx


static func _fire(d: FlowBurstData, aim: Vector2) -> ShaderMaterial:
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("lean", aim.normalized())
	for k: String in ["pop", "burn_from", "burn_time", "smoke_from", "smoke_time", "smoke_a", "shade_a", "spike_k", "rough", "flash", "rim_w"]:
		m.set_shader_parameter(k, d.get(k))
	return m


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	if data.fire:
		(material as ShaderMaterial).set_shader_parameter("t", _t)


func _draw() -> void:
	if data.fire:
		draw_rect(Rect2(-_r, -_r, _r * 2.0, _r * 2.0), Color.WHITE)
