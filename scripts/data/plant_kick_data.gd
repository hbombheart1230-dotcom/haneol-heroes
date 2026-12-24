class_name PlantKickData
extends Resource
## 세운 것이 땅에 박히는 순간 (30, PlantKickFx): 떨어져 꽂히고, 발치에서 흙줄기가 솟고 흙덩이가 튀었다 떨어진다.
@export_group("흙 색")
@export var soil: Color = Color(0.36, 0.25, 0.15)
@export var soil_light: Color = Color(0.74, 0.58, 0.38)
@export var ink: Color = Color(0.09, 0.065, 0.045)
@export_group("튐")
## 흙덩이 수, 덩이 크기 (px), 세기 (방향 빠르기·높이 배율), 사는 초.
@export var clods: int = 13
@export var clod_px: Vector2 = Vector2(4.0, 11.0)
@export var power: float = 0.62
@export var life: float = 0.85
## 솟는 흙줄기 수와 세기.
@export var jets: int = 12
@export var jet_power: float = 0.95
@export var jet_life: float = 0.3
@export_group("꽂힘")
## 이만큼 위(px)에서 이 초 안에 내려와 박힌다 (그림만 — 막는 것은 처음부터).
@export var drop_px: float = 64.0
@export var drop_time: float = 0.06
