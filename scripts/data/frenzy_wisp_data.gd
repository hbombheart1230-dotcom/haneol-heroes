class_name FrenzyWispData
extends Resource
## 광폭 대장 몸에서 피어오르는 기운 (12-22 사용자 "기운이나 에너지로 자연스럽게 붓터치 넣고", FrenzyWisps가 그린다):
## 발치·어깨에서 쓸려 올라가는 마른 붓획 몇 가닥. 한 획씩 그어졌다가 꼬리부터 지워진다. 대장마다 색·수·굵기·빠르기만 바꾼다.
## 길이·굵기·자리는 그려진 몸 키(발에서 머리 위)와 반 너비의 몫.

@export_group("획")
## 한 번에 떠 있는 획 수 · 굵기 (몸 키 몫, 작은 쪽~큰 쪽) · 길이 (몸 키 몫).
@export var count: int = 10
@export var width: Vector2 = Vector2(0.04, 0.065)
@export var length: Vector2 = Vector2(0.6, 0.9)
## 어깨 획의 길이 (발치 획의 몫) — 머리 위로 멀리 날아가지 않게.
@export var shoulder_length: float = 0.6
## 그어지는 시간 · 점 하나가 마르기까지 (초). 꼬리가 먼저 마른다.
@export var draw_time: Vector2 = Vector2(0.6, 0.95)
@export var dry_time: float = 0.95
## 발치에서 나는 몫 (나머지는 어깨).
@export_range(0.0, 1.0) var foot_share: float = 0.62
## 눈에 보이는 몸 (반 너비, 키) = 몸 반지름 × 그림 배율 × 이 값 (시마즈 촬영에서 잼: 73 · 220). 그림 칸 높이(GuardIcon.head_top)는 빈 둘레까지라 4분의 1쯤 크다.
@export var body_k: Vector2 = Vector2(1.1, 3.33)
## 흔들림: 옆으로 휘는 각(도)과 초당 횟수.
@export var sway_deg: float = 38.0
@export var sway_hz: float = 0.75
@export var tex: Texture2D

@export_group("색")
@export var ink: Color = Color(0.045, 0.035, 0.04, 0.97)
## 획 안쪽 결에만 비치는 원소 빛: 색(알파 = 세기) · 획 굵기 대비 폭.
@export var ember: Color = Color(0.7, 0.31, 0.08, 0.85)
@export_range(0.0, 1.0) var ember_width: float = 0.45

@export_group("움직임")
## 몸이 움직일 때 뒤로 끌리는 몫 (0 = 몸에 붙음, 1 = 그 자리에 남음).
@export_range(0.0, 1.0) var drag: float = 0.4
## 치기 gather초 전부터 몸 쪽으로 모이고 (초당 끌리는 몫), 치는 순간 release_count 획이 바깥으로 풀린다 (빠르기 배율).
@export var gather: float = 0.24
@export var gather_pull: float = 5.0
@export var release_count: int = 3
@export var release_speed: float = 2.2
