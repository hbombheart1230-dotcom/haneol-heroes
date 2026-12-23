class_name BeeStreamData
extends Resource
## 한 줄기로 나는 벌 떼 수치 (BeeStream, 묵포공 덩굴 숨기 12-23). 판정·예고는 건드리지 않는다.

@export_group("줄기")
## 벌 수 · 줄기를 따라 벌 사이(px) · 벌 크기(px) · 줄기에서 벗어나는 폭(px, 앞 → 꼬리).
@export var count: int = 46
@export var gap: float = 14.0
@export var size: Vector2 = Vector2(27.0, 38.0)
@export var wander: Vector2 = Vector2(6.0, 20.0)
## 앞머리 빠르기(px/초) · 방향을 트는 힘(1/초) · 예고 원 밖으로 도는 틈(px).
@export var speed: float = 760.0
@export var steer: float = 13.0
@export var clear: float = 34.0
@export_group("흩어짐")
## 떨어지는 순간 밖으로 터져 나가는 빠르기(px/초) · 느려짐(1/초) · 사라지는 시간(초).
@export var burst: Vector2 = Vector2(420.0, 760.0)
@export var drag: float = 3.4
@export var fade: float = 0.5
