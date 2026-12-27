class_name AnwiBreakData
extends SetPieceSceneData
## 명량 (33): 안위의 판옥선 한 척이 왼쪽 아래에서 오른쪽 위로 적진을 가로지르고, 뱃머리에서 갈라진 물마루 두 줄이 양옆 끝까지 밀려간다.
## 길과 퍼지는 때는 판정과 같은 획 하나 (BattleEventData.sweep.strokes[0]). 크기는 화면 폭 몫, 때 u는 AllyShow와 같다 (큰 타 = 0).

@export_group("배")
@export var ship_width: float = 0.62
@export var climb_deg: float = 16.0  ## 뱃머리를 든 기울기
@export var pitch: Vector2 = Vector2(5.0, 1.5)  ## 물을 타고 앞뒤로 끄덕이는 각도(도)·빠르기(Hz)
@export var heave: float = 0.02  ## 물결에 오르내리는 높이
@export var row_hz: float = 2.6
@export var sail_sway: Vector2 = Vector2(0.06, 0.9)

@export_group("갈라진 물길 (흰 거품 획)")
@export var wake: AllyWakeData
@export var rows: int = 20  ## 길을 따라 거품을 떨구는 자리 수 (양옆, 가까운 것과 먼 것)
@export var reach: Vector2 = Vector2(0.1, 0.62)  ## 거품이 밀려나 멈추는 거리: 물 앞의 빠르기로 떠나 저마다 이만큼에서 선다
@export var dry: Vector2 = Vector2(0.4, 0.75)  ## 마르기까지
@export var turn: float = 0.55  ## 갈라진 물의 기운 각도 (라디안)

@export_group("물마루 덩이")
@export var crest: SetPieceCrowdData  ## 한 장 물마루 그림, 낱낱이 따로 솟고 부서진다
@export var crest_rise: float = 0.12  ## 솟는 시간
@export var crest_life: Vector2 = Vector2(0.45, 0.75)  ## 부서지기까지 (짧게는, 길게는)
@export var foam_size: float = 2.1  ## 거품 획 크기 (AllyWake 대비)
@export var hero_clear: float = 200.0  ## 영웅·적장 옆 (덩이 반 폭까지) 이만큼(px) 안의 덩이는 몸 아래로

@export_group("물보라")
@export var foam_tex: Texture2D  ## 낱장 (3 × 2칸)
@export var foam_frame: float = 0.06
@export var bow_foam: float = 0.36  ## 뱃머리 물보라 크기
@export var break_foam: float = 0.26  ## 덩이가 부서질 때
@export var leave: Vector2 = Vector2(0.35, 0.65)  ## 큰 타 뒤 물이 걷히는 때


func painter() -> String:
	return "res://scripts/world/hazards/anwi_break_painter.gd"


func after_time() -> float:
	return leave.y


func warm_textures() -> Array[Texture2D]:
	return [wake.foam_tex, wake.deep_tex, crest.tex, foam_tex]
