class_name CraneWingData
extends SetPieceSceneData
## 한산 학익진 (33): 판옥선들이 아래에서 노 저어 들어와 넓은 V(학의 두 날개)로 벌어지고, 배들이 지나온 물길이 날개마다 붓 획 하나로 남는다.
## 자리는 화면 몫 (x = 화면 폭, y = 화면 높이, 가운데 0, 오른 날개 기준 — 왼 날개는 거울). 시간 u는 AllyShow와 같다 (치는 순간 0).

@export_group("날개 (굽은 줄의 네 점)")
@export var arm_open: PackedVector2Array = PackedVector2Array([Vector2(0.02, 0.50), Vector2(0.16, 0.34), Vector2(0.36, 0.04), Vector2(0.44, -0.30)])
@export var arm_shut: PackedVector2Array = PackedVector2Array([Vector2(0.02, 0.50), Vector2(0.20, 0.34), Vector2(0.38, 0.06), Vector2(0.29, -0.32)])
@export var close: Vector2 = Vector2(-0.3, 0.0)  ## 오므라드는 때 (처음 → 끝)

@export_group("물길 (이어진 붓 획 하나)")
@export var tex: Texture2D  ## 꼬리는 가늘고 머리에 흰 물마루가 선 붓 획
@export var tint: Color = Color(0.94, 0.97, 1.0, 1.0)
@export var width: float = 0.20
@export var water_leave: Vector2 = Vector2(0.2, 0.5)  ## 물길이 갈라져 사라지는 때

@export_group("판옥선")
@export var slots: PackedFloat32Array = PackedFloat32Array([0.32, 0.54, 0.76, 0.97])  ## 날개 줄에서 배가 서는 자리 (가운데 배 → 끝 배)
@export var ship_width: float = 0.40
@export var tilt_deg: float = 9.0  ## 뱃머리가 안쪽 위를 보는 기울기
@export var sail_from: float = -0.15  ## 들어오기 전 자리 (줄 아래, 화면 밖)
@export var sail_time: float = 0.8
@export var sail_step: float = 0.05  ## 끝 배가 앞서고 가운데 배가 늦게
@export var recoil: Vector2 = Vector2(20, 0.3)  ## 쏠 때 밀리는 거리(px), 돌아오는 시간(초)
@export var mirror: Color = Color(0.03, 0.06, 0.12, 0.42)  ## 물에 비친 어둠
@export var ship_leave: Vector2 = Vector2(0.95, 1.5)  ## 배가 옆으로 물러나는 때

@export_group("포")
@export var flight: float = 0.2  ## 포탄이 나는 시간
@export var arc: float = 0.35  ## 포물선 높이 (AllyShowData.arc_height 대비)
@export var volley_scale: float = 1.5  ## 마지막 일제 포의 불·연기 크기
@export var smoke_size: float = 180.0
@export var smoke_life: float = 0.5
@export var smoke_color: Color = Color(0.96, 0.98, 1.0, 0.95)
@export var pillar_tex: Texture2D  ## 물기둥 낱장 (3 × 2칸)
@export var pillar_size: Vector2 = Vector2(200, 240)  ## 차례 포 · 일제 포의 물기둥 칸 크기(px)
@export var pillar_frame: float = 0.075  ## 낱장 한 칸의 시간


func painter() -> String:
	return "res://scripts/world/hazards/crane_wing_painter.gd"


func after_time() -> float:
	return ship_leave.y
