class_name LassoSnareData
extends Resource
## 올가미 낚기 (30 갈로한 간판, LassoSnareFx): 머리 위에서 돌며 커지는 고리 → 풀려 날아가 맞는 원에 눕고 → 치는 순간 확 조임 → 줄이 팽팽해지며 땅에 끌린 자국.
## 그림일 뿐: 피해·판정·묶는 시간은 EnemyAttackData 그대로. 고리가 눕는 넓이 = 판정 원.
@export_group("돌리기")
## 돌리는 고리의 반지름 (가로, 세로 px): 예고 처음 → 끝.
@export var loop_from := Vector2(40.0, 15.0)
@export var loop_to := Vector2(104.0, 40.0)
## 한 초에 도는 수: 예고 처음 → 끝.
@export var spin := Vector2(1.3, 6.5)
## 돌리는 높이 (몸 키의 배).
@export var lift: float = 2.45
## 던지기 직전 고리를 뒤로 젖히는 px와 초.
@export var back_px: float = 46.0
@export var back_time: float = 0.12
@export_group("던지기와 조이기 (초)")
## 치기 이만큼 앞서 던진다 (치는 순간 땅에 눕게).
@export var fly: float = 0.2
## 날아가며 솟는 px.
@export var arc_px: float = 44.0
## 누웠다가 확 조이는 데 걸리는 초 (느리게 떼어져 끝에서 가장 빠르다: 맞는 원에 누운 고리가 한 틀은 보이게).
@export var cinch: float = 0.14
## 허리에 조인 고리의 반지름.
@export var held := Vector2(25.0, 9.0)
## 걸린 뒤 줄이 떠는 px (빠르게 잦아든다).
@export var twang_px: float = 9.0
## 빗나가 되감기는 초, 풀려 떨어지는 초.
@export var reel: float = 0.34
@export var drop: float = 0.4
@export_group("줄과 흙")
@export var wide: float = 20.0
## 대장이 영웅보다 화면 위에 있을 때 줄이 몸 뒤로 지나는 길이 (허리에서 머리 위까지 px).
@export var behind_px: float = 84.0
@export var dust := Color(0.93, 0.85, 0.66, 0.8)
@export var furrow := Color(0.15, 0.085, 0.04, 1.0)
@export var furrow_px: float = 24.0
@export var furrow_long: float = 92.0
