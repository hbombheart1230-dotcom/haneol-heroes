class_name StrokeReveal
extends RefCounted
## 붓 획 그어짐 (시험 12-16 안 가, data/vfx/stroke_reveal.tres): 기술 그림 노드에 ink_stroke 셰이더를 씌우고
## 노드 나이에 따라 칠함(draw_on) → 머묾 → 마름(erode)을 셰이더에 넘긴다. 끄면(on = false) 아무것도 하지 않는다.
## 노드마다 재질 하나 (노드가 이미 자기 그리기 묶음이라 그리기 호출은 늘지 않는다).

const SHADER := preload("res://shaders/ink_stroke.gdshader")
const PATH := "res://data/vfx/stroke_reveal.tres"

static var _data: StrokeRevealData


static func data() -> StrokeRevealData:
	if _data == null:
		_data = load(PATH) as StrokeRevealData
		if _data == null:
			_data = StrokeRevealData.new()
	return _data


## 켜져 있으면 node에 재질을 씌운다. axis: 획 방향(UV), tail_dry: 꼬리 먼저 마름.
static func attach(node: CanvasItem, axis: Vector2 = Vector2.RIGHT, tail_dry: float = 0.0) -> void:
	var d := data()
	if not d.on or node == null:
		return
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("axis", axis)
	m.set_shader_parameter("soft", d.soft)
	m.set_shader_parameter("jitter", d.jitter)
	m.set_shader_parameter("front_ink", d.front_ink)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("noise_uv", d.noise_uv)
	m.set_shader_parameter("tail_dry", tail_dry)
	m.set_shader_parameter("erode_gain", d.erode_gain)
	node.material = m
	update(node, 0.0, 1.0)


## t: 노드 나이(초), life: 노드 전체 수명(초). 마름은 수명 끝 erode_share 몫 동안.
static func update(node: CanvasItem, t: float, life: float) -> void:
	var m := node.material as ShaderMaterial if node else null
	if m == null or m.shader != SHADER:
		return
	var d := data()
	m.set_shader_parameter("reveal", progress(t, d.draw_on))
	var dry_from := life * (1.0 - d.erode_share)
	m.set_shader_parameter("erode", clampf((t - dry_from) / maxf(life - dry_from, 0.001), 0.0, 1.0))


## 칠함 진행 (빨리 그어지고 끝에서 느려진다).
static func progress(t: float, draw_on: float) -> float:
	var k := clampf(t / maxf(draw_on, 0.001), 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 2.0)
