class_name FrenzyContourData
extends Resource
## 광폭 기운 (12-22 사용자 "기운이나 에너지로 자연스럽게 붓터치"): 지금 몸 그림의 윤곽에서 자라는 마른 붓결 (FrenzyContour).
## 길이는 세계 px. 다른 대장은 ember 색만 바꾼 자료를 건다.

## 위를 보는 윤곽에서 자라는 길이 (가장 짧은 결, 가장 긴 결). 몸 먹 테두리가 앞 ~10px을 덮으니 보이는 길이는 그만큼 짧다.
@export var rise: Vector2 = Vector2(6, 58)
## 몸 아래쪽 윤곽(다리)의 길이 몫. 끌릴 때는 다 자란다 (뒤에 남는 자국).
@export_range(0.0, 1.0) var low_share: float = 0.12

@export_group("색")
@export var ink: Color = Color(0.05, 0.043, 0.047, 0.92)
## 갉힌 가장자리 안쪽 빛 (알파 = 세기). 빨강 안 됨.
@export var ember: Color = Color(0.75, 0.33, 0.09, 0.85)

@export_group("붓결")
## 결 촘촘함 (1/px)과 위로 흐르는 빠르기.
@export var grain: float = 0.21
@export var flow: float = 1.6
## 결이 흔들리는 폭 (0 = 곧은 결). 크면 불 혀처럼 보인다 (12-22 사용자 '불덩이는 부자연스러워').
@export var sway: float = 0.08

@export_group("움직임")
## 끌림: 빠르기(px/초) × drag초, 위 끝 drag_max px. 부드럽게 따라가는 빠르기 drag_ease (1/초).
@export var drag: float = 0.12
@export var drag_max: float = 62.0
@export var drag_ease: float = 9.0
## 치기 gather초 전부터 길이 × gather_to로 몸에 붙었다가, 치는 순간 × release로 길어지고 release_time초에 돌아온다.
@export var gather: float = 0.26
@export var gather_to: float = 0.2
@export var release: float = 1.6
@export var release_time: float = 0.4
