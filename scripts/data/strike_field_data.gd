class_name StrikeFieldData
extends Resource
## 위험한 곳을 가득 채우는 필살 마지막 타 한 벌 (StrikeField, 33): 칠 때 저마다 움직이는 조각들의 색·때. 그림만 — 판정·예고·때는 필살이 정한다.

@export var palette: FlowPaletteData
## 조각 칸의 한 변 px (칸마다 하나, 칸 안에서 어긋남).
@export var cell_px: float = 100.0
## 영웅 자리에서 바깥으로 번지는 빠르기 px/초: 한가운데가 칠 때 정확히, 먼 곳은 조금 늦게.
@export var ripple: float = 5200.0
## 친 뒤 머무는 초 (x = 먼저 치는 쪽, y = 나중) · 삭는 초.
@export var stay: Vector2 = Vector2(0.3, 0.5)
@export var fade: float = 0.4
@export var shake: float = 1.4


func shader() -> Shader:
	return null


func make() -> StrikeField:
	return null
