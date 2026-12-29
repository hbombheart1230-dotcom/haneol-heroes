class_name AnwiBreakData
extends SetPieceSceneData
## 명량 안위의 배 (33 → 35, 사용자 12-28): 왼쪽 가장자리에서 판옥선 뱃머리 하나가 크게 밀고 들어와 (AllyBowsData), 적진을 비스듬히 가로질러 포격한다. 바닥은 판 그대로.
## 닿는 때는 판정과 같은 획 하나 (BattleEventData.sweep.strokes[0]): 배 앞 비스듬한 줄이 먼저, 양옆 끝이 나중. 때 u는 AllyShow와 같다 (큰 타 = 0).

@export var bows: AllyBowsData
@export var salvos: PackedFloat32Array = PackedFloat32Array([-1.0, -0.88, -0.76, -0.64, -0.52, -0.4])  ## 쏘는 때 (포탄은 저마다 다른 거리로 갈라져 난다)
@export var last_scale: float = 1.25  ## 마지막 포의 불·연기 크기
@export var grid: Vector2i = Vector2i(5, 5)  ## 닿는 자리: 화면을 나눈 칸마다 하나
@export var scatter: float = 0.3  ## 칸 가운데에서 비키는 몫
@export var burst_size: Vector2 = Vector2(185, 240)  ## 닿은 자리의 크기 (px, 작게는 · 크게는)
@export var flight: Vector2 = Vector2(0.18, 0.42)  ## 포탄이 나는 시간 (짧게는 · 길게는)
@export var arc: float = 0.5  ## 포물선 높이 (AllyShowData.arc_height 대비)


func painter() -> String:
	return "res://scripts/world/hazards/anwi_break_painter.gd"


func after_time() -> float:
	return bows.leave.y


func warm_textures() -> Array[Texture2D]:
	return bows.warm_textures()
