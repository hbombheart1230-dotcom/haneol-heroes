class_name ShockwaveFx
extends Node2D
## 맞는 순간 화면 일렁임 (12-16 사용자 고름 '라'): 적 자리 둘레 사각 하나에서 화면 그림을 고리 모양으로 살짝 밀어낸다 (shock_time ≤ 0.15초).
## 덮지 않고 비튼다 (색을 더하지 않음). 화면 그림 읽기라 이 사각에 그리기 1 + 화면 복사 1.

const SHADER := preload("res://shaders/shockwave.gdshader")

var life: float = 0.13
var radius: float = 150.0
var _t: float = 0.0
var _rect: ColorRect
var _mat: ShaderMaterial


static func make(d: ImpactExtrasData) -> ShockwaveFx:
	var s := ShockwaveFx.new()
	s.life = d.shock_time
	s.radius = d.shock_radius
	s._mat = ShaderMaterial.new()
	s._mat.shader = SHADER
	s._mat.set_shader_parameter("strength", d.shock_strength)
	s._mat.set_shader_parameter("width", d.shock_width)
	s.z_as_relative = false
	s.z_index = 6  # 그림 위에서 비튼다 (색은 더하지 않음)
	return s


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.size = Vector2.ONE * radius * 2.0
	_rect.position = -Vector2.ONE * radius
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	add_child(_rect)
	_update()


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	_update()


func _update() -> void:
	var k := clampf(_t / maxf(life, 0.001), 0.0, 1.0)
	_mat.set_shader_parameter("progress", k)
