class_name FlowPaletteData
extends Resource
## 그림 없이 그리는 효과의 색 한 벌 (12-23, shaders/flow_common): 쓸기와 터짐이 같이 쓴다. 원소마다 하나.

@export var hot: Color = Color(1, 0.97, 0.9)
@export var core: Color = Color(1, 0.82, 0.35)
@export var body: Color = Color(0.94, 0.41, 0.1)
## 식은 끝. 붉은 채움(예고)·핏빛으로 읽히지 않게 갈색 쪽.
@export var deep: Color = Color(0.54, 0.27, 0.09)
## 삭고 남는 것 (불 = 연기·재, 물 = 거품, 눈 = 가루).
@export var ash_dark: Color = Color(0.48, 0.455, 0.435)
@export var ash_light: Color = Color(0.84, 0.82, 0.79)
@export var ink: Color = Color(0.165, 0.09, 0.07)


## 셰이더 재질을 만들고 색·공용 잡음·씨를 넣는다. 잡음은 판 시작에 만든 것 (새로 만들면 S20이 첫 공격에 멈칫).
func material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("seed", VfxRng.f())
	for k: String in ["hot", "core", "body", "deep", "ink"]:
		m.set_shader_parameter(k + "_col", get(k))
	m.set_shader_parameter("ash_dark", ash_dark)
	m.set_shader_parameter("ash_light", ash_light)
	return m
