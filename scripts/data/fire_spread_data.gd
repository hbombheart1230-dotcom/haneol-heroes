class_name FireSpreadData
extends SetPieceSceneData
## 노량 (33): 오른쪽에 늘어선 판옥선이 불화살을 쏘고, 처음 꽂힌 자리에서 불길 세 갈래가 왼쪽·아래로 번져 화면을 덮는다.
## 갈래의 길과 때는 판정과 같은 획 (BattleEventData.sweep.strokes). 크기는 화면 폭 몫, 때 u는 AllyShow와 같다 (큰 타 = 0).

@export_group("배 (오른쪽에서 들어옴, 뱃머리는 왼쪽)")
@export var ship_at: PackedVector2Array = PackedVector2Array([Vector2(0.86, 0.22), Vector2(0.95, 0.50), Vector2(0.84, 0.80)])  ## 서는 자리 (화면 몫, 왼쪽 위가 0)
@export var ship_width: PackedFloat32Array = PackedFloat32Array([0.38, 0.44, 0.35])
@export var ship_late: PackedFloat32Array = PackedFloat32Array([0.0, 0.12, 0.05])  ## 늦게 떠나는 시간(초)
@export var ship_time: PackedFloat32Array = PackedFloat32Array([0.55, 0.7, 0.62])  ## 들어오는 시간(초)
@export var ship_lean: PackedFloat32Array = PackedFloat32Array([7.0, 11.0, 5.0])  ## 기운 각도(도)
@export var ship_leave: Vector2 = Vector2(0.25, 0.8)
@export var row_hz: float = 1.8
@export var wake: AllyWakeData
@export var sail_sway: Vector2 = Vector2(0.045, 0.6)

@export_group("불화살")
@export var arrows: int = 4  ## 갈래마다 (첫 발은 갈래의 뿌리, 나머지는 불이 닿기 조금 앞서 그 앞에)
@export var arrow_flight: Vector2 = Vector2(0.28, 0.4)  ## 나는 시간 (짧게는, 길게는)
@export var arrow_size: Vector2 = Vector2(130, 32)
@export var tip_fire: float = 26.0  ## 촉에 붙은 불의 반지름(px)
@export var arrow_arc: float = 90.0

@export_group("불길")
@export var flames: int = 34  ## 갈래마다 불꽃 수
@export var flame_size: Vector2 = Vector2(24, 52)  ## 불꽃 반지름 (작게는, 크게는 px)
@export var flame_side: float = 0.2  ## 길에서 옆으로 흩는 거리
@export var flame_colors: PackedColorArray = PackedColorArray([Color(1.0, 0.52, 0.12), Color(1.0, 0.66, 0.24), Color(0.95, 0.42, 0.1)])
@export var catch_time: float = 0.16  ## 붙어서 다 솟기까지
@export var surge: Vector2 = Vector2(0.45, 0.22)  ## 큰 타에 더 솟는 몫, 가라앉는 시간(초)
@export var flame_leave: Vector2 = Vector2(0.12, 0.75)  ## 꺼지는 때 (이른 것, 늦은 것)
@export var hero_clear: float = 120.0  ## 영웅·적장 옆 이만큼(px) 안에서 몸을 가리는의 불꽃은 몸 아래로

@export var under_red: float = 0.5  ## 붉은 예고 위의 불꽃 키 (몫): 예고 테두리가 이어져 보이게
@export var by_lead: float = 0.65  ## 영웅·적장 둘레 불꽃 키 (몫)

@export_group("탄 자국 (끊어진 그을음 조각)")
@export var char_tex: Texture2D
@export var char_bits: int = 9  ## 갈래마다 끊어진 그을음 조각 수
@export var char_size: Vector2 = Vector2(0.2, 0.055)  ## 조각 하나의 길이·폭 (화면 폭 몫)
@export var char_color: Color = Color(0.1, 0.07, 0.07, 0.4)


func painter() -> String:
	return "res://scripts/world/hazards/fire_spread_painter.gd"


func after_time() -> float:
	return maxf(flame_leave.y + 0.1, ship_leave.y)


func warm_textures() -> Array[Texture2D]:
	return [char_tex, wake.foam_tex, wake.deep_tex]
