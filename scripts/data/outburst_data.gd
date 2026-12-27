class_name OutburstData
extends Resource
## 몸에서 한 번의 힘으로 밖으로 쏟아지는 떼 (OutburstFx, 33 욕심 떨치기: 큰 그림 조각을 둘레에 붙이던 것 대신). 겉모습만.

enum Look { BEE, BAMBOO }

@export var look: Look = Look.BEE
## 줄 수 × 한 줄에 선 수: 줄마다 앞에서 뒤로 잇달아 나간다 (벌떼는 줄지어, 잎은 한 줄에 하나둘).
@export var lines: int = 14
@export var per_line: int = 4
## 한 줄에서 뒤따르는 것 사이 (초) · 줄에서 벗어나는 각 (rad).
@export var lag: float = 0.028
@export var stray: float = 0.09
## 크기 (px, 작은 것 ~ 큰 것) · 폭의 몫 (길이에 대한).
@export var size: Vector2 = Vector2(13, 18)
@export var width_k: float = 1.0
## 나가는 자리: 판정 반지름의 몫 (떠나는 곳 → 멎는 곳, 멎는 곳은 줄마다 이 사이).
@export var from_k: float = 0.3
@export var reach: Vector2 = Vector2(0.62, 1.0)
## 다 나가는 데 걸리는 시간 · 옅어지는 시간 (초) · 맞는 순간 이미 나간 몫.
@export var fly: float = 0.3
@export var fade: float = 0.16
@export var head: float = 0.05
## 나가며 한쪽으로 휘는 각 (rad) · 스스로 도는 각 (rad, 잎).
@export var curl: float = 0.35
@export var spin: float = 0.0


func count() -> int:
	return lines * per_line


func life() -> float:
	return lag * (per_line - 1) + fly + fade
