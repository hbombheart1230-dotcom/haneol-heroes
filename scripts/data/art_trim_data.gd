class_name ArtTrimData
extends Resource
## 지금 그림의 손질 (12-23 사용자 '갈다합은 1번이 나은데 어쩐다'): 그림의 힘은 그대로 두고 맞는 곳이 가장 진하게 읽히게 한다 (ArtTrim).
## 판정 밖은 옅게, 사라질 때는 고운 가루로. 겹치던 같은 그림은 한 장만.

## 판정 밖 진하기와, 판정 끝에서 거기까지 옅어지는 거리(px).
@export var outside: float = 0.35
@export var soft_px: float = 70.0
## 사라지는 가루의 고움 (잡음 배율, 클수록 잘다)과 색 (알파 = 물드는 몫).
@export var grain: float = 6.0
@export var powder: Color = Color(1, 1, 1, 0.5)
## 손질할 기술 (move_name, 비었으면 resource_name). 비면 모든 부채꼴·내려찍기·둘레 기술.
@export var moves: PackedStringArray = PackedStringArray()
