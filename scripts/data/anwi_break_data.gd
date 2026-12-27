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

@export_group("갈라진 물길 (붓 획 두 줄)")
@export var wake_tex: Texture2D  ## 꼬리는 가늘고 머리에 흰 물마루가 선 붓 획
@export var wake_width: float = 0.24
@export var wake_ripple: Vector2 = Vector2(0.03, 1.6)  ## 물길이 굽이치는 폭·물결 수
@export var wake_time: float = 0.85  ## 뱃머리에서 이만큼(초) 앞까지의 물길이 남는다

@export_group("물마루 덩이")
@export var crest: SetPieceCrowdData  ## 한 장 물마루 그림, 낱낱이 따로 솟고 부서진다
@export var crest_rise: float = 0.12  ## 솟는 시간
@export var crest_life: Vector2 = Vector2(0.55, 0.9)  ## 부서지기까지 (짧게는, 길게는)
@export var hero_clear: float = 120.0  ## 영웅 둘레 이만큼(px) 안의 덩이는 몸 아래로

@export_group("물보라")
@export var foam_tex: Texture2D  ## 낱장 (3 × 2칸)
@export var foam_frame: float = 0.06
@export var bow_foam: float = 0.36  ## 뱃머리 물보라 크기
@export var break_foam: float = 0.26  ## 덩이가 부서질 때
@export var leave: Vector2 = Vector2(0.15, 0.55)  ## 큰 타 뒤 물이 걷히는 때


func painter() -> String:
	return "res://scripts/world/hazards/anwi_break_painter.gd"


func after_time() -> float:
	return leave.y


func warm_textures() -> Array[Texture2D]:
	return [wake_tex, crest.tex, foam_tex]
