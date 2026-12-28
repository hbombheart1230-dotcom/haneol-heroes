class_name FlareTonguesData
extends Resource
## 솟는 불길 한 겹 (StageFlareData, 33): 같은 붓 혀(발밑 불의 그림) 몇 가닥이 어디서 얼마나 높이 솟나. 불·흙·먹 연기가 색만 다르다.

@export var count: int = 7
## 가장 높은 가닥의 키, 붓 띠의 반폭, 뿌리가 벌어진 폭 (맞는 반지름의 몫).
@export var tall: float = 1.5
@export var wide: float = 0.3
@export var spread: float = 0.5
## 바깥 가닥이 눕는 정도 (0 = 곧게 위로).
@export var lean: float = 0.3
## 늦게 솟기 시작하는 초와 저마다 사그라드는 때 (초, 가장 이른·늦은).
@export var late: float = 0.0
@export var leave: Vector2 = Vector2(0.4, 0.7)
@export var colors: PackedColorArray = PackedColorArray([Color(0.95, 0.42, 0.12), Color(1.0, 0.66, 0.24)])
