class_name PushStrokeData
extends Resource
## 앞으로 미는 한 획 (30, PushStrokeFx + shaders/push_stroke): 밀어내는 찌르기 띠 (EnemyAttackData.push_distance)를 그림 없이 엔진이 긋는다.
## 색: hot = 미는 앞날, core → body → deep = 뒤로 끌리는 붓결, ink = 앞날 바깥 먹 한 올.
@export var palette: FlowPaletteData
@export_group("시간 (초)")
@export var draw: float = 0.13
@export var hold: float = 0.05
## 몸 쪽(꼬리)부터 마르는 초.
@export var dry: float = 0.4
## 맞는 칸에 이미 나간 몫.
@export var start_k: float = 0.3
@export_group("꼴")
## 앞날이 둥글게 나온 정도 (띠 폭의 몫), 꼬리 폭 (띠 폭의 몫), 밝은 앞날 굵기 (px).
@export var bow: float = 0.42
@export var tail_k: float = 0.34
@export var edge_px: float = 8.0


func life() -> float:
	return draw + hold + dry
