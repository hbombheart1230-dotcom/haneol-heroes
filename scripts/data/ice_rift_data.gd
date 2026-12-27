class_name IceRiftData
extends StrikeFieldData
## 세 갈래 금에서 솟는 얼음 창 (IceRift, 33 이만주 필살): 굳으면 금이 바깥으로 기어가고, 칠 때 영웅 자리부터 금을 따라 얼음 창이 잇달아 솟는다.

## 창 키 px: 금 위의 큰 것 · 가장자리의 작은 것 · 영웅 자리의 가장 큰 것.
@export var spine_px: Vector2 = Vector2(130.0, 205.0)
@export var edge_px: Vector2 = Vector2(55.0, 105.0)
@export var lead_px: float = 270.0
## 금을 따라 큰 창 사이 px · 금 한 마디의 길이 px.
@export var step_px: float = 74.0
@export var crack_px: float = 128.0
## 금이 기어가는 초 (치기 전부터) · 솟는 초.
@export var creep: float = 0.62
@export var grow: float = 0.07


func shader() -> Shader:
	return IceRift.SHADER


func make() -> StrikeField:
	return IceRift.new()
