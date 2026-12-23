class_name FlowPieceFx
extends Node2D
## 그래픽 띠 위에 부딪치는 순간만 얹는 그림 조각 (12-23, FlowPieceData). 띄우거나 키우지 않고 안쪽부터 찢긴다. 그리기 한 번.

const SHADER := preload("res://shaders/flow_piece.gdshader")

var data: FlowPieceData
var _px := 100.0
var _t := 0.0


static func make(d: FlowPieceData, palette: FlowPaletteData, radius: float) -> FlowPieceFx:
	var fx := FlowPieceFx.new()
	fx.data = d
	fx._px = radius * d.size
	var m := palette.material(SHADER)
	m.set_shader_parameter("part_at", d.part_at)
	m.set_shader_parameter("part_half", d.part_half)
	m.set_shader_parameter("own_colour", 1.0 if d.own_colour else 0.0)
	m.set_shader_parameter("gain", d.gain)
	fx.material = m
	fx.visible = d.wait <= 0.0
	return fx


func _process(delta: float) -> void:
	_t += delta
	var k := (_t - data.wait) / data.time
	visible = k >= 0.0 and k < 1.0
	if k >= 1.0:
		queue_free()
	else:
		(material as ShaderMaterial).set_shader_parameter("torn", maxf(k, 0.0))


func _draw() -> void:
	var s := data.art.get_size()
	draw_texture_rect_region(data.art, Rect2(Vector2.ONE * -_px * 0.5, Vector2.ONE * _px), Rect2((data.part_at - data.part_half) * s, data.part_half * 2.0 * s))
