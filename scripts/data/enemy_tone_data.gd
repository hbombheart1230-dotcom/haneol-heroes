class_name EnemyToneData
extends Resource
## 무대 색 맞추기 (12-14 묵포공 '다 반만 빼기' + Codex 손질): 원래 그림 색이 먹 그림 무대와 따로 노는 적의 몸 색을
## 셰이더에서 고친다 (shaders/enemy_tone.gdshaderinc, 실시간 3D·구운 그림 모두). 이 자료는 텍스처를 바꾸지 않는다.
## EnemyData.tone에 넣은 적만 켜진다. 빨강(예고 전용)·금색(무력화 전용)은 쓰지 않는다.

## 몸 채도 배율 (1 = 그대로, 0 = 먹 단색, 1 위 = 더 짙게: 3D 적은 EnemyData.sat_override를 받지 않는다).
@export_range(0.0, 1.6) var saturation: float = 1.0
## 붉은 천(붉은 정도가 높은 곳)을 바꿀 색과 비율. 몸의 빨강을 없애는 데 쓴다.
@export var cloth_color: Color = Color(0.2, 0.2, 0.2)
@export_range(0.0, 1.0) var cloth_mix: float = 0.0
## 따뜻한 털(주황·갈색)에 섞을 색과 비율.
@export var warm_color: Color = Color(0.2, 0.2, 0.2)
@export_range(0.0, 1.0) var warm_mix: float = 0.0
## 어두운 곳을 먹으로 덮는 색과 진하기 (묵직함).
@export var shadow_color: Color = Color(0.07, 0.07, 0.09)
@export_range(0.0, 1.0) var shadow: float = 0.0
## 밝은 곳(얼굴·발·꼬리 끝 흰 털)만 더하는 밝기 — 먹 그림자와 명암 대비.
@export var highlight: float = 0.0
## 몸 전체 밝기 더하기.
@export var lift: float = 0.0
## 3D 먹선 덮어쓰기 (음수 = Live3DHeroData.ink 그대로): 바깥 먹선 굵기(px).
@export var line_px: float = -1.0
## 우두머리 먹 테두리 덮어쓰기 (음수 = BossInk 값 그대로): 두께(px)·진하기.
@export var ink_outline_px: float = -1.0
@export var ink_outline_alpha: float = -1.0


## 재질에 넣는다 (BossInk.apply 뒤에 불러야 먹 테두리 덮어쓰기가 남는다).
func apply(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tone_on", true)
	m.set_shader_parameter("tone_sat", saturation)
	m.set_shader_parameter("tone_cloth", cloth_color)
	m.set_shader_parameter("tone_cloth_mix", cloth_mix)
	m.set_shader_parameter("tone_warm", warm_color)
	m.set_shader_parameter("tone_warm_mix", warm_mix)
	m.set_shader_parameter("tone_shadow_color", shadow_color)
	m.set_shader_parameter("tone_shadow", shadow)
	m.set_shader_parameter("tone_high", highlight)
	m.set_shader_parameter("tone_lift", lift)
	if line_px >= 0.0:
		m.set_shader_parameter("line_px", line_px)
	if ink_outline_px >= 0.0:
		m.set_shader_parameter("ink_outline_px", ink_outline_px)
	if ink_outline_alpha >= 0.0:
		m.set_shader_parameter("ink_outline_alpha", ink_outline_alpha)
