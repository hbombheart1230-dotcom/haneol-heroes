class_name ClawRakeData
extends Resource
## 발톱 네 줄 수치 (ClawRake, 묵포공 앞발 할퀴기 12-23): 부채 판정 안에 긋는 붓 획. 판정·예고는 건드리지 않는다.

## 붓 (그림·긋는 시간·마르는 시간).
@export var stroke: ElementStrokeData
## 줄마다 반지름 (부채 반지름의 몫, 바깥부터) · 굵기(px) · 그 줄이 늦는 시간(초).
@export var radii: PackedFloat32Array = PackedFloat32Array([0.88, 0.7, 0.52, 0.35])
@export var width: float = 46.0
@export var stagger: float = 0.018
## 부채 각의 이 몫을 긋고, 안쪽에서 바깥으로 이만큼(제 반지름의 몫) 비껴 나간다.
@export var sweep: float = 0.94
@export var slant: float = 0.1
