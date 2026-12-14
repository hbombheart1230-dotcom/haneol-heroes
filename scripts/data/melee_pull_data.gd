class_name MeleePullData
extends Resource
## 평타 한 타를 내려치기 직전에 둘레 적을 끌어당긴다 (사용자 12-08 '오케이': 광개토 3타 — 1·2타 내딛기 그대로, 3타 직전 약 50px 당긴 뒤 쾅).
## 움직임은 크게 날리기(EnemyLaunch)를 그대로 쓰고, 적 배율(knockback_scale × 갑옷)을 따라 우두머리·갑옷 정예는 안 끌린다.
## BasicAttackData.melee_pull에 둔다 (없으면 끔). 4타 착지 고리 가운데가 비어 있으니 3타에서만 (메인 12-08).

## 몇째 타에서 (연계 번호, 0이면 끔).
@export var step: int = 3
## 끄는 거리 상한(px). 당길 점에 몸이 닿으면 그 앞에서 선다.
@export var px: float = 50.0
## 당길 점: 영웅에서 휘두르는 쪽으로 이 타 칼 거리 × reach_share.
@export var reach_share: float = 0.55
## 당길 점 둘레 이 반지름(px) 안의 적만.
@export var radius: float = 210.0
## 켜면 졸병만 끌린다 (정예·우두머리는 그대로). 사용자 12-09 '1번 너무 강력' → 3타 끌기를 없애지 않고 약하게 (메인).
@export var grunts_only: bool = false
## 켜면 우두머리급(대장·중간 우두머리, CritterSwat.is_boss_tier)만 빠진다 — 정예·중장병은 끌린다 (사용자 12-14 '18.9 손맛': 210/50 되돌리되 대장 빼고).
@export var skip_bosses: bool = false
## 끌리는 시간(초). 칼이 닿기 end_before초 전에 끝나게 더 줄인다.
@export var time: float = 0.16
@export var end_before: float = 0.03
## 끌리는 동안 뜨는 높이(px, 그림만).
@export var lift_px: float = 0.0
