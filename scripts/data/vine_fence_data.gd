class_name VineFenceData
extends Resource
## 덩굴 울타리 (VineFence, EnemyAttackData.fence): 우두머리와 영웅 사이에 서는 원 토막 줄. 빈틈 하나, 몇 초 뒤 사라지고, 내닫기로 부순다.

## 울타리 토막 수(빈틈 칸 포함)와 토막 하나의 반지름(px). 줄 길이 = pieces × 2 × piece_radius.
@export var pieces: int = 7
@export var piece_radius: float = 34.0
## 빈틈으로 비워 두는 칸 수 (붙은 칸). 영웅이 지나갈 폭은 gap_pieces × 2 × piece_radius.
@export var gap_pieces: int = 2
## 우두머리→영웅 방향으로 영웅 자리에서 이만큼(px) 앞(우두머리 쪽)에 선다 (영웅을 가두지 않게).
@export var stand_off: float = 170.0
@export var duration: float = 6.0
## 내닫기가 토막에 이만큼(px) 가까이 닿으면 그 토막이 부서진다.
@export var break_margin: float = 28.0
@export var color: Color = Color(0.3, 0.46, 0.2, 1.0)
@export var alpha: float = 0.5
@export var fade: float = 0.6
