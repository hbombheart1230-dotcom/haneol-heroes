class_name ClawRakeData
extends Resource
## 발톱 네 줄 수치 (ClawRake, 묵포공 앞발 할퀴기 12-23): 부채 판정 안에 긋는 붓 획. 판정·예고는 건드리지 않는다.

## 줄마다 반지름 (부채 반지름의 몫, 바깥부터) · 굵기(px) · 그 줄이 늦는 시간(초).
@export var radii: PackedFloat32Array = PackedFloat32Array([0.9, 0.72, 0.54, 0.37])
@export var width: float = 40.0
@export var stagger: float = 0.018
## 긋는 시간 · 머무는 시간 · 꼬리부터 마르는 시간 (초).
@export var draw_on: float = 0.09
@export var hold: float = 0.13
@export var dry: float = 0.22
## 부채 각의 이 몫을 긋고, 안쪽에서 바깥으로 이만큼(반지름의 몫) 비껴 나간다.
@export var sweep: float = 0.94
@export var slant: float = 0.12
@export var ink: Color = Color(0.17, 0.10, 0.02)
@export var body: Color = Color(0.88, 0.63, 0.16)
@export var core: Color = Color(1.0, 0.96, 0.78)
