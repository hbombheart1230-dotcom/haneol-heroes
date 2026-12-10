class_name StatBandRow
extends Resource
## 적 능력치 배율 한 줄 (EnemyStatBands.rows). 사용자 12-07 "그냥 적 스탯으로 조정하자 공속 이속 공격력 체력":
## 우두머리 손잡이(행동)로 먼저 맞추고 남는 몫을 이 배율로 메운다. 맞는 줄은 모두 곱한다 (넓은 줄 × 좁은 줄).

enum Tier { GRUNT, ELITE, MID, BOSS, FRENZY }

## 전장 id (&"" = 모든 전장, 원정도 그 전장 줄을 받는다).
@export var stage: StringName = &""
## 0 보통 · 1 어려움 · 2 지옥 (-1 = 모두).
@export var difficulty: int = -1
## 졸병(막힘: 언제나 1, 사용자 12-07) · 정예 · 중간 우두머리 · 우두머리(광폭 전후 모두) · 광폭(우두머리 위에 광폭 켜진 동안만 더, 공속·공격력만 먹음).
@export var tier: Tier = Tier.GRUNT
## 체력 배율.
@export var hp: float = 1.0
## 공격력 배율 (닿기·예고 공격·큰 한 방까지).
@export var damage: float = 1.0
## 이동 속도 배율.
@export var move: float = 1.0
## 공격 속도 배율: 공격 사이 쉬는 시간(cooldown) ÷ 이 값. 예고(windup)·회복은 그대로 (읽힘·때릴 틈 지키기).
@export var attack_speed: float = 1.0


func matches(p_stage: StringName, p_difficulty: int, p_tier: Tier) -> bool:
	return tier == p_tier and (stage == &"" or stage == p_stage) and (difficulty < 0 or difficulty == p_difficulty)
