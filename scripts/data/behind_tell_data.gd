class_name BehindTellData
extends Resource
## 등 뒤 예고 알림 값 (BehindTell, 사용자 12-07 시험 — Fold 맞은 기록 '모르게 맞음' 1위가 등 뒤):
## 영웅이 보는 쪽 기준 뒤 반원에서 예고를 시작한 적 쪽으로, 영웅 곁에 짧은 붓 표시 하나. 예고 색(인주)은 쓰지 않는다.

## 0 끔, 1 먹 물결(영웅 둘레 그쪽으로 붓 호 하나), 2 금빛 붓 쉼표(영웅에서 그쪽으로 짧은 금 획), 3 발밑 먹 번짐(그쪽 발치에 먹 튐).
@export_range(0, 3) var style: int = 0
## 보이는 시간 (초).
@export var life: float = 0.3
## 한꺼번에 보이는 수 (오래된 것부터 뺀다).
@export var max_shown: int = 2
## 뒤로 치는 기준: 보는 방향과 적 쪽의 내적이 이 값보다 작으면 뒤 (0 = 뒤 반원).
@export var back_dot: float = 0.0
## 이보다 먼 적은 알리지 않는다 (세계 px).
@export var reach: float = 700.0
## 표시 자리 (화면 px): 몸 가운데 높이, 영웅에서 떨어진 거리.
@export var body_up: float = 44.0
@export var radius: float = 62.0
## 먹·금 (빨강은 예고 몫).
@export var ink: Color = Color(0.07, 0.06, 0.08, 0.9)
@export var gold: Color = Color(0.9, 0.72, 0.28, 1.0)
