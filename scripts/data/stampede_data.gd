class_name StampedeData
extends StrikeFieldData
## 가로지르는 띠를 짓밟고 지나가는 말 떼 (Stampede, 33 갈로한 필살): 말마다 크기·빠르기·걸음이 다르고, 발굽이 디딘 자리마다 흙이 패고 먼지가 굽이쳐 인다.

@export var rider: EnemyData
## 말 떼 몸의 대비 (타는 적의 body_contrast와 따로: 그 적의 색을 고쳐도 필살의 말은 그대로, 12-29).
@export var contrast: float = 1.2
## 말마다 한 줄: x = 띠 가운데에서 옆으로 (px, 아래가 +), y = 앞장선 말보다 뒤처진 px, z = 크기, w = 빠르기의 배.
@export var riders: PackedVector4Array = PackedVector4Array()
## 앞장선 말의 빠르기 px/초 · 달리는 틀의 초당 칸 · 솟는 높이 px · 앞뒤로 까딱이는 각 (rad).
@export var pace: float = 1080.0
@export var fps: float = 25.0
@export var hop_px: float = 11.0
@export var rock: float = 0.075
## 발굽 하나가 일으키는 먼지의 길이 px (작은 것 · 앞장선 말의 큰 것).
@export var plume_px: Vector2 = Vector2(100.0, 215.0)


func shader() -> Shader:
	return Stampede.SHADER


func make() -> StrikeField:
	return Stampede.new()
