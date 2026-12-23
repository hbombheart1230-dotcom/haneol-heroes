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

@export_group("맞은 데만 번쩍")
## 몸 전체가 이미 밝을 때 (예고 번쩍·받아치기 번쩍·몸 전체 맞음 번쩍) 맞은 데 번쩍 세기 배율 (헷갈리지 않게).
@export var spot_bright_mult: float = 0.35
## 켜면 몸 전체 번쩍(BossFlash)은 큰 타에만 (강타·큰 피해 숫자), 나머지 타는 맞은 데만.
@export var body_flash_big_only: bool = true
## 맞은 자리: 몸 가운데에서 맞은 쪽으로 몸 반지름의 이 몫만큼 (세로는 화면 눕힘 ×0.5).
@export var spot_inset: float = 0.45
