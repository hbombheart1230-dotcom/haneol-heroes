class_name ChaseDashData
extends Resource
## 따라붙는 내닫기 (우두머리·중간 우두머리, BossFeelData.chase_dash): 평소 걷는 속도는 그대로, 영웅이 멀리 떨어지면
## 붉은 인주 예고(좁고 옅은 띠 — 피해 돌진의 넓은 띠와 구별) 뒤 짧게 내달려 거리를 좁힌다. 맞히는 공격이 아니라 따라붙는 이동.
## 사용자 0.4.3 "중간 우두머리나 우두머리 속도가 좀 빨라야 될 듯, 쟤들도 대쉬를 주는 건 어때?" → 안 B.
## 어려움·지옥은 chance·cooldown만 바꿔 빈도를 올린다 (BossChaseDash).

## 영웅이 이보다 멀면 내닫는다. 실제 문턱은 이것과 (지금 단계 공격 중 가장 긴 trigger_range + reach_margin) 가운데 큰 쪽:
## 공격이 닿는 거리 안에서는 기존 돌진·공격이 그 몫을 한다.
@export var trigger_dist: float = 600.0
@export var reach_margin: float = 40.0
## 예고(초): 발밑에서 영웅 쪽으로 띠가 차오른다.
@export var windup: float = 0.6
## 내닫는 빠르기(px/초)와 한 번 최대 거리(px). 영웅과 stop_dist만큼 남기고 멈춘다.
@export var speed: float = 900.0
@export var max_dist: float = 420.0
@export var stop_dist: float = 220.0
## 이보다 짧게 갈 거리면 내닫지 않는다 (px).
@export var min_dist: float = 60.0
## 한 번 내닫은 뒤 다음까지(초).
@export var cooldown: float = 3.0
## 조건이 맞을 때 내닫는 몫 (0~1, 결정적: 몫을 쌓아 1이 되면 내닫는다 — 시뮬 씨앗과 무관). 난이도로 올린다.
@export_range(0.0, 1.0) var chance: float = 1.0
## 막혀(벽·장애물) 다 못 가도 내닫기를 끝내는 여유 (초, 갈 거리/실제 속도 뒤에 더한다).
@export var stuck_grace: float = 0.25
## 이보다 세게 밀려나면 예고·내닫기를 그만둔다 (넉백 속도 px/초).
@export var knock_cancel: float = 150.0
## 내닫는 동안 영웅에 닿으면 주는 피해 (0 = 따라붙기만, 기본).
@export var contact_damage: int = 0

@export_group("예고 그림")
## 띠 폭의 반(px)과 진하기 (피해 돌진 띠보다 좁고 옅게).
@export var band_half_width: float = 14.0
@export_range(0.0, 1.0) var band_alpha: float = 0.5
