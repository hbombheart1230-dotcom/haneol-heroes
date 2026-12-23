class_name AcornFallData
extends Resource
## 떨어지는 도토리 수치 (AcornFall, 묵포공 도토리 벼락 12-23): 때·물리·크기·색. 판정·예고(BossMarkData)는 건드리지 않는다.

@export_group("떨어짐")
## 닿기 이만큼(초) 전부터 · 이 높이(px)에서 떨어진다. 큰 것은 판정이 터지는 순간 가운데에 닿는다.
@export var fall_time: float = 0.36
@export var height: float = 640.0
## 자리마다 따라 떨어지는 작은 것 수 · 그 때의 흔들림(초).
@export var small_count: int = 5
@export var small_late: Vector2 = Vector2(-0.03, 0.14)
@export_group("물리")
@export var gravity: float = 2600.0
## 튐 (위로 되돌아오는 몫) · 튈 때 옆으로 남는 몫 · 구를 때 느려짐(1/초) · 큰 것이 닿고 옆으로 튀는 빠르기(px/초).
@export var bounce: float = 0.44
@export var keep: float = 0.74
@export var roll_drag: float = 2.3
@export var kick: Vector2 = Vector2(110.0, 220.0)
@export var small_kick: Vector2 = Vector2(140.0, 420.0)
@export_group("크기와 끝")
## 도토리 반길이(px): 큰 것 · 작은 것 (처음~끝 사이).
@export var big: float = 54.0
@export var small: Vector2 = Vector2(14.0, 23.0)
## 닿은 뒤 이만큼(초) 머물다 fade초에 사라진다.
@export var stay: float = 1.5
@export var fade: float = 0.35
## 떨어질 때 뒤에 끌리는 획의 길이(px). 닿는 순간 튀는 획: 시간(초) · 굵기(px) · 수 · 색.
@export var streak: float = 190.0
@export var hit_time: float = 0.26
@export var hit_width: float = 34.0
@export var splash: int = 9
@export var ink: Color = Color(0.07, 0.055, 0.04)
@export var flash: Color = Color(1.0, 0.93, 0.72)
@export var shake: float = 0.28
