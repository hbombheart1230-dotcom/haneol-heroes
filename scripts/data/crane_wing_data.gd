class_name CraneWingData
extends Resource
## 한산 학익진의 날개 (33): 화면 아래 가운데에서 난 붓 획 팔 하나마다 물마루 깃이 겹겹이 붙어 펴지고, 깃 끝에 판옥선이 선다.
## 길이는 모두 화면 몫 (x = 화면 폭, y = 화면 높이, 가운데 0, 오른 날개 기준 — 왼 날개는 거울). 시간 u는 AllyShow와 같다 (치는 순간 0).

@export var tex: Texture2D  ## 꼬리는 가늘고 머리에 흰 물마루가 선 붓 획
@export var tint: Color = Color(0.94, 0.97, 1.0, 1.0)

@export_group("팔 (굽은 줄의 네 점)")
@export var arm_fold: PackedVector2Array = PackedVector2Array([Vector2(0, 0.36), Vector2(0.22, 0.42), Vector2(0.30, 0.38), Vector2(0.34, 0.32)])
@export var arm_open: PackedVector2Array = PackedVector2Array([Vector2(0, 0.36), Vector2(0.34, 0.36), Vector2(0.20, 0.08), Vector2(0.27, -0.12)])
@export var arm_shut: PackedVector2Array = PackedVector2Array([Vector2(0, 0.36), Vector2(0.34, 0.32), Vector2(0.24, 0.06), Vector2(0.10, -0.06)])
@export var arm_width: float = 0.10
@export var arm_taper: float = 0.3  ## 팔 끝이 가늘어지는 몫 (끝 깃 속으로)
@export var arm_uv: Vector2 = Vector2(0.05, 0.62)

@export_group("깃")
@export var feathers: int = 8
@export var root_from: float = 0.22  ## 첫 깃이 붙는 팔 자리 (끝 깃 = 1)
@export var spread_deg: Vector2 = Vector2(50, 2)  ## 팔에서 벌어진 각 (맨 아래 깃 → 끝 깃)
@export var length: Vector2 = Vector2(0.36, 0.54)
@export var width: Vector2 = Vector2(0.17, 0.19)
@export var bow: float = 0.09  ## 깃이 바깥으로 휜 몫 (길이 대비)
@export var root_taper: float = 0.35  ## 깃 뿌리가 가늘게 시작하는 몫 (팔에서 자라난 듯)
@export var feather_uv: Vector2 = Vector2(0.5, 1.0)

@export_group("때 (초)")
@export var open_time: float = 0.62  ## 팔이 펴지는 시간 (예고 시작부터)
@export var feather_delay: float = 0.1
@export var feather_step: float = 0.035  ## 깃마다 늦게
@export var feather_time: float = 0.42
@export var close: Vector2 = Vector2(-0.17, 0.1)  ## 오므라드는 때 (처음 → 끝)
@export var close_spread: float = 0.75  ## 오므라들 때 깃이 접히는 몫
@export var leave: Vector2 = Vector2(0.35, 0.9)  ## 물보라로 갈라져 사라지는 때

@export_group("판옥선")
@export var ships: int = 5  ## 날개 하나에
@export var ship_width: float = 0.27
@export var ship_edge: float = 0.3  ## 배가 화면 옆으로 나가도 되는 몫 (배 폭 대비)
@export var recoil: Vector2 = Vector2(16, 0.3)  ## 쏠 때 밀리는 거리(px), 돌아오는 시간(초)
@export var flight: float = 0.28  ## 포탄이 나는 시간
@export var arc: float = 0.55  ## 포물선 높이 (AllyShowData.arc_height 대비)
