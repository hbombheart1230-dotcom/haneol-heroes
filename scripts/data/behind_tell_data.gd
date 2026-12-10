class_name BehindTellData
extends Resource
## 등 뒤 예고 알림 값 (BehindTell, 사용자 12-07 결정 '금빛 붓 쉼표' — Fold 맞은 기록 '모르게 맞음' 1위가 등 뒤):
## 영웅이 보는 쪽 기준 뒤 반원에서 예고를 시작한 적 쪽으로, 영웅 곁에 짧은 금 붓 획 하나. 예고 색(인주)은 쓰지 않는다.

## 켜기 (끄면 적을 훑지도 그리지도 않는다).
@export var on: bool = true
## 보이는 시간 (초).
@export var life: float = 0.3
## 한꺼번에 보이는 수 (오래된 것부터 뺀다).
@export var max_shown: int = 2
## 뒤로 치는 기준: 보는 방향과 적 쪽의 내적이 이 값보다 작으면 뒤 (0 = 뒤 반원).
@export var back_dot: float = 0.0
## 이보다 먼 적은 알리지 않는다 (세계 px).
@export var reach: float = 700.0
## 표시 자리 (화면 px): 몸 가운데 높이, 획이 시작하는 거리, 획 길이(처음·다 뻗음), 굵기.
@export var body_up: float = 44.0
@export var radius: float = 54.0
@export var length_start: float = 36.0
@export var length_grow: float = 46.0
@export var thick: float = 20.0
## 금 획과 그 밑 먹 그림자 (빨강은 예고 몫).
@export var gold: Color = Color(0.9, 0.72, 0.28, 1.0)
@export var shadow: Color = Color(0.07, 0.06, 0.08, 0.7)
