class_name CavalrySceneData
extends SetPieceSceneData
## 만주 395 고구려 기병 돌격 (33, 아군 지원 ㉡): 구운 달리기 한 줄(쪽빛 옷·잿빛 말)에서 말마다 제 칸·박자·크기·자리로 찍는 쐐기.
## 길과 때는 판정(SetPieceSweepData.strokes[0])과 같다: 쐐기 끝이 획의 머리, 말은 그 뒤에 줄줄이 (줄 = 한 줄에 선 말). 자리는 화면 몫.

@export var crowd: SetPieceCrowdData  ## 달리기 시트와 낱낱의 들쭉날쭉한 몫
@export var rows: PackedInt32Array = PackedInt32Array([1, 2, 3, 3, 4])  ## 쐐기: 맨 앞 하나 → 뒤로 갈수록 넓어짐 (말 수 = 합)
@export var row_gap: float = 0.15  ## 줄 간격 (화면 폭 몫)
@export var lane_gap: float = 0.12  ## 한 줄 안 말 간격 (화면 높이 몫)
@export var tip_back: float = 0.35  ## 줄이 넓을수록 이만큼 더 뒤로 (옆 말은 앞 말보다 뒤: 쐐기 모양, 옆 간격 비)
@export var drift: float = 0.05  ## 나아간 거리가 말마다 다른 폭 (화면 폭 몫)
@export var hop: float = 5.0  ## 달릴 때 위아래로 뜨는 px
@export var shadow: Texture2D  ## 발밑 먹 번짐 (말마다 제 크기)
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.34)
@export var shadow_size: Vector2 = Vector2(170, 60)
@export var seed_value: int = 395
@export var after: float = 0.5


func painter() -> String:
	return "res://scripts/world/hazards/cavalry_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if crowd and crowd.tex:
		out.append(crowd.tex)
	return out
