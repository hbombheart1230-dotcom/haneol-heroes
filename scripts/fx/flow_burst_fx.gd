class_name FlowBurstFx
extends Node2D
## 그림 없이 그리는 터짐 (12-23, FlowBurstData): 네모 한 장 + 잡음 셰이더 (그늘·연기·불을 한 번에). 조각은 FlowShards가 따로 그린다.
## 보이는 끝 = 판정 끝, 몸 아래, 게임 시간. 난수는 VfxRng.

const SHADER := preload("res://shaders/flow_burst.gdshader")

var data: FlowBurstData
var _r := 100.0
var _t := 0.0


## at = 터지는 가운데, aim = 던져진 쪽, radius = 판정 끝.
static func play(parent: Node, d: FlowBurstData, at: Vector2, aim: Vector2, radius: float) -> FlowBurstFx:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var fx := FlowBurstFx.new()
	fx.data = d
	fx._r = radius
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("lean", aim.normalized())
	for k: String in ["pop", "burn_from", "burn_time", "smoke_from", "smoke_time", "smoke_a", "shade_a", "spike_k", "rough", "flash", "rim_w"]:
		m.set_shader_parameter(k, d.get(k))
	fx.material = m
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = at
	fx.add_child(FlowShards.make(d, aim, radius))
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	(material as ShaderMaterial).set_shader_parameter("t", _t)


func _draw() -> void:
	draw_rect(Rect2(-_r, -_r, _r * 2.0, _r * 2.0), Color.WHITE)
