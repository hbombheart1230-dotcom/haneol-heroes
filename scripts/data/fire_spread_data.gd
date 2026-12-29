class_name FireSpreadData
extends SetPieceSceneData
## 노량 (33 → 35 → 37): 오른쪽 가장자리에서 밀고 들어온 판옥선 뱃머리 셋이 졸병이 뭉친 자리에 불화살을 꽂고, 꽂힌 자리마다 불자리가 터진다. 낮은 불이 앞선 불자리에서 다음 불자리로 기어가 잇는다.
## 때는 판정과 같은 획 (BattleEventData.sweep.strokes): 불자리는 제 졸병이 쓰러지는 때에 붙는다. 크기는 화면 폭 몫, 때 u는 AllyShow와 같다 (큰 타 = 0).

@export_group("배 (오른쪽 가장자리에서 뱃머리만)")
@export var bows: AllyBowsData
@export var shot_scale: float = 0.7  ## 불화살을 쏘는 포구 불·연기의 크기 (대포 대비)

@export_group("불화살")
@export var arrow_flight: Vector2 = Vector2(0.28, 0.4)  ## 나는 시간 (짧게는, 길게는)
@export var arrow_size: Vector2 = Vector2(165, 42)
@export var tip_fire: float = 34.0  ## 촉에 붙은 불의 반지름(px)
@export var arrow_arc: float = 90.0

@export_group("불길")
@export var nests: Vector2i = Vector2i(13, 20)  ## 불화살이 꽂히는 불자리 수, 불화살 없이 옮겨붙은 것까지 가장 많이
@export var group: float = 105.0  ## 이만큼(px) 안에 뭉친 졸병은 불자리 하나로
@export var nest_gap: float = 165.0  ## 졸병 없는 바닥에 꽂힌 불자리가 다른 불자리와 벌어지는 거리(px)
@export var catch_near: float = 120.0  ## 쓰러지는 졸병 이만큼(px) 안에 불이 없으면 그 발밑에 옮겨붙는다
@export var nest_size: Vector2 = Vector2(50, 96)  ## 불자리 가운데 불의 반지름 (졸병 하나, 넷 이상 px)
@export var side_size: Vector2 = Vector2(0.3, 0.62)  ## 둘레 불의 크기 (가운데 불 몫)
@export var creep_size: Vector2 = Vector2(12, 21)  ## 불자리 사이를 기어가는 낮은 불 (px)
@export var creep_step: float = 40.0  ## 기어가는 불의 사이(px)
@export var creep_far: float = 400.0  ## 이보다 먼 불자리는 잇지 않는다
@export var tongues: Vector3 = Vector3(5, 0.36, 0.5)  ## 불 하나의 혀 수, 폭, 혀 반폭 (서로 겹쳐 한 몸으로)
@export var root_arc: float = 0.4  ## 혀 뿌리가 한 줄로 서지 않게 휘는 몫
@export var by_prop: float = 20.0  ## 큰 소품 앞의 불은 이만큼(px 반지름)까지만 (소품에 겹쳐 떠 보이지 않게)
@export var pop: float = 1.0  ## 불화살이 꽂히는 순간 가운데 불이 더 솟는 몫
@export var burst: float = 2.6  ## 꽂힌 자리의 널조각·먼지 크기 (가운데 불 반지름 몫)
@export var flame_colors: PackedColorArray = PackedColorArray([Color(1.0, 0.52, 0.12), Color(1.0, 0.66, 0.24), Color(0.95, 0.42, 0.1)])
@export var catch_time: float = 0.16  ## 붙어서 다 솟기까지
@export var surge: Vector2 = Vector2(1.2, 0.34)  ## 큰 타에 더 솟는 몫 (가장 큰 불, 작은 불은 덜), 가라앉는 시간(초)
@export var flame_leave: Vector2 = Vector2(0.12, 0.75)  ## 꺼지는 때 (작은 불, 큰 불)
@export var hero_clear: float = 120.0  ## 영웅·적장 옆 이만큼(px) 안에서 몸을 가리는의 불꽃은 몸 아래로

@export var by_lead: float = 0.65  ## 영웅·적장 둘레 불꽃 키 (몫)

@export_group("탄 자국 (끊어진 그을음 조각)")
@export var char_tex: Texture2D
@export var char_size: Vector2 = Vector2(1.9, 0.62)  ## 조각 하나의 길이·폭 (가운데 불 반지름 몫)
@export var char_color: Color = Color(0.07, 0.05, 0.05, 0.6)
@export var glow_color: Color = Color(1.0, 0.45, 0.12, 0.3)  ## 불이 타는 동안 바닥에 비친 빛 (붓 조각)


func painter() -> String:
	return "res://scripts/world/hazards/fire_spread_painter.gd"


func after_time() -> float:
	return maxf(flame_leave.y + 0.1, bows.leave.y)


func warm_textures() -> Array[Texture2D]:
	var out := bows.warm_textures()
	out.append(char_tex)
	return out
