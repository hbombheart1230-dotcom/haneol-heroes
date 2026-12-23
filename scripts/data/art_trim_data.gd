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
## 손질할 기술 (move_name, 비었으면 resource_name).
@export var moves: PackedStringArray = PackedStringArray()
## 부채꼴 기술은 이름과 상관없이 모두 손질한다 (이어 치기·어려움 뽑기 기술은 이름이 없어 목록에서 빠졌다, 12-23).
@export var all_cones: bool = false
## 끄면 손질하는 기술에 원소 획을 긋지 않는다 (그림 한 장만).
@export var strokes: bool = true
@export_group("움직임 (12-23)")
## 기술(move_name, 비었으면 resource_name) → ArtMotionData: 이 기술은 그림이 그어지지 않고 온전히 나와 움직인다. 없으면 제자리.
@export var motions: Dictionary = {}
