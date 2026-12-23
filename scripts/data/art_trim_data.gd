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
@export_group("밀어내는 움직임 (12-23)")
## 이 기술은 같은 그림이 몸에서 바깥으로 밀려 나가며 흩어진다 (칼 베기와 구별되게). 부채꼴이면 그쪽으로, 온 둘레면 사방으로.
@export var push_moves: PackedStringArray = PackedStringArray()
## 처음 크기 (공격 자리를 가운데로 한 배율) → push_time초에 제 크기 → 흩어지며 push_out배까지 push_fly초.
@export var push_from: float = 0.55
@export var push_time: float = 0.16
@export var push_out: float = 1.3
@export var push_fly: float = 0.6
