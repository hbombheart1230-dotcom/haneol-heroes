class_name CraneWingData
extends SetPieceSceneData
## 한산 학익진 (33): 판옥선들이 아래에서 노 저어 들어와 넓은 V(학의 두 날개)로 벌어지고, 배마다 지나온 자리에 흰 거품이 두 갈래로 벌어지다 끊겨 마른다 (AllyWake).
## 자리는 화면 몫 (x = 화면 폭, y = 화면 높이, 가운데 0, 오른 날개 기준 — 왼 날개는 거울). 시간 u는 AllyShow와 같다 (치는 순간 0).

@export_group("날개 (굽은 줄의 네 점)")
@export var arm_open: PackedVector2Array = PackedVector2Array([Vector2(0.12, 0.40), Vector2(0.16, 0.36), Vector2(0.36, 0.09), Vector2(0.50, -0.36)])
@export var arm_shut: PackedVector2Array = PackedVector2Array([Vector2(0.12, 0.40), Vector2(0.17, 0.36), Vector2(0.34, 0.09), Vector2(0.41, -0.38)])
@export var close: Vector2 = Vector2(-0.3, 0.0)  ## 오므라드는 때 (처음 → 끝)

@export_group("판옥선")
@export var slots: PackedFloat32Array = PackedFloat32Array([0.28, 0.50, 0.73, 0.97])  ## 날개 줄에서 배가 서는 자리 (가운데 배 → 끝 배)
@export var ship_width: float = 0.38
@export var wake: AllyWakeData
@export var tilt_deg: float = 9.0  ## 뱃머리가 안쪽 위를 보는 기울기
@export var sail_from: float = -0.15  ## 들어오기 전 자리 (줄 아래, 화면 밖)
@export var sail_time: float = 0.8
@export var sail_step: float = 0.05  ## 끝 배가 앞서고 가운데 배가 늦게
@export var recoil: Vector2 = Vector2(20, 0.3)  ## 쏠 때 밀리는 거리(px), 돌아오는 시간(초)
@export var mirror: Color = Color(0.03, 0.06, 0.12, 0.42)  ## 물에 비친 어둠
@export var ship_leave: Vector2 = Vector2(0.95, 1.5)  ## 배가 옆으로 물러나는 때

@export_group("배마다 다르게 (왼 날개 끝 → 오른 날개 끝, 쏘는 차례)")
@export var ship_scale: PackedFloat32Array = PackedFloat32Array([0.92, 1.08, 0.98, 0.90, 0.94, 1.04, 1.12, 0.86])  ## 크기
@export var ship_late: PackedFloat32Array = PackedFloat32Array([0.0, 0.07, 0.0, 0.10, 0.02, 0.12, 0.03, 0.09])  ## 늦게 떠나는 시간(초)
@export var ship_pace: PackedFloat32Array = PackedFloat32Array([0.95, 1.0, 1.15, 1.0, 1.2, 0.95, 1.12, 1.0])  ## 들어오는 데 걸리는 시간 배율
@export var ship_lean: PackedFloat32Array = PackedFloat32Array([2.0, -3.0, 1.5, -2.0, 3.0, -1.5, 2.5, -2.5])  ## 더 기운 각도(도)
@export var ship_shift: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(0.015, -0.012), Vector2(-0.01, 0.01), Vector2(0.012, 0.012), Vector2(0.0, -0.01), Vector2(0.02, 0.014), Vector2(-0.012, -0.016), Vector2(0.0, 0.02)])  ## 줄에서 비킨 자리 (화면 몫, x는 바깥쪽)
@export var sail_sway: Vector2 = Vector2(0.035, 0.55)  ## 돛이 바람에 쏠리는 폭 (배 높이 비)·빠르기(Hz)

@export_group("포")
@export var flight: float = 0.2  ## 포탄이 나는 시간
@export var arc: float = 0.35  ## 포물선 높이 (AllyShowData.arc_height 대비)
@export var volley_scale: float = 1.2  ## 마지막 일제 포의 불·연기 크기
@export var flame_tex: Texture2D  ## 포구 불: 왼쪽이 굵고 오른쪽으로 갈라지는 붓 불꽃
@export var flame_size: Vector2 = Vector2(185, 80)
@export var flame_life: float = 0.17
@export var hero_clear: float = 130.0  ## 포구가 영웅·적장에서 이만큼(px) 안이면 불·연기를 몸 아래 층에
@export var soot: Vector3 = Vector3(56, 120, 0.42)  ## 포구 먹 연기 (처음 크기, 다 퍼진 크기 px, 걷히는 시간 초)
@export var soot_color: Color = Color(0.2, 0.2, 0.26, 0.6)
@export var smoke_size: float = 180.0
@export var smoke_life: float = 0.5
@export var smoke_color: Color = Color(0.96, 0.98, 1.0, 0.76)
@export var pillar_tex: Texture2D  ## 물기둥 낱장 (3 × 2칸)
@export var pillar_size: Vector2 = Vector2(200, 240)  ## 차례 포 · 일제 포의 물기둥 칸 크기(px)
@export var pillar_frame: float = 0.075  ## 낱장 한 칸의 시간


func painter() -> String:
	return "res://scripts/world/hazards/crane_wing_painter.gd"


func after_time() -> float:
	return ship_leave.y


func warm_textures() -> Array[Texture2D]:
	return [wake.foam_tex, wake.deep_tex, flame_tex, pillar_tex]
