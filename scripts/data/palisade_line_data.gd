class_name PalisadeLineData
extends SetPieceSceneData
## 대마도 (33): 목책 세 줄이 화면 아래부터 위로 솟는다. 줄마다 말뚝이 한쪽 끝에서 다른 끝으로 하나씩 박히고, 큰 타에 온 줄이 한 번 더 솟구친 뒤 저마다 스러진다.
## 줄의 자리와 때는 판정과 같은 획 (BattleEventData.sweep.strokes, 획 하나 = 줄 하나). 때 u는 AllyShow와 같다 (큰 타 = 0).

@export var stake: SetPieceCrowdData  ## 말뚝 시트: 서 있는 목책 그림을 말뚝 다섯으로 나눈 칸. count = 줄마다 수.
@export var rise: Vector2 = Vector2(0.045, 0.06)  ## 솟는 시간 (빠르게는, 느리게는)
@export var overshoot: float = 0.4  ## 솟을 때 넘치는 몫 (튀었다 멈춤)
@export var settle: float = 0.16
@export var last_row: float = 1.35  ## 마지막 줄(맨 위, 큰 타) 말뚝의 크기 배율, 다시 솟는 몫은 두 배
@export var lean_deg: float = 7.0  ## 말뚝마다 기운 각도 (±)
@export var lunge: Vector2 = Vector2(0.2, 0.2)  ## 큰 타에 다시 솟는 몫, 가라앉는 시간(초)
@export var sink: Vector2 = Vector2(0.28, 0.62)  ## 스러지는 때 (이른 것, 늦은 것)
@export var sink_time: float = 0.16
@export var hero_clear: float = 120.0  ## 영웅·적장 옆 이만큼(px) 안에서 몸을 가리는의 말뚝은 몸 아래로

@export_group("밑동에서 튀는 흙")
@export var soil: SetPieceCrowdData  ## 흙 튐 그림 (오른쪽이 끝), size = 길이·폭
@export var soil_life: float = 0.32
@export var soil_color: Color = Color(0.62, 0.44, 0.28, 0.95)

@export_group("흙먼지")
@export var dust: float = 0.17  ## 크기 (화면 폭 몫)
@export var dust_life: float = 0.4
@export var dust_color: Color = Color(0.86, 0.8, 0.68, 0.75)


func painter() -> String:
	return "res://scripts/world/hazards/palisade_line_painter.gd"


func after_time() -> float:
	return sink.y + sink_time


func warm_textures() -> Array[Texture2D]:
	return [stake.tex, soil.tex]
