class_name BossHitTierData
extends Resource
## 대장을 칠 때 네 단계 손맛 (12-23 사용자 "무력화 아닐 때, 무적보다는 약하게, 칼 안 박히는 느낌"): BossHitTier가 고르고 건다.
## 잡몹·정예·중장은 그대로 (대장만). 값은 여기 한 곳 (data/feel/boss_hit_tiers.tres).

## 무적 (광폭 외침·단계 무적): 튕김.
@export var bounce: BossHitTierRow
## 평소 (갑옷, 받는 피해 × armor): 덜 박힘.
@export var armor: BossHitTierRow
## 휘청 (받는 피해 × 1): 박힘.
@export var stagger: BossHitTierRow
## 기꺾 (그로기): 가장 깊게.
@export var groggy: BossHitTierRow
