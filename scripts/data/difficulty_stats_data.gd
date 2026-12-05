class_name DifficultyStatsData
extends Resource
## 난이도 단계의 수치 손잡이 한 줄 (DifficultyData.stats). 사용자 2026-12-07: 지옥만 수치 조정 인정 —
## 보통·어려움은 '적이 똑똑해지는 것'만 (stats 빈 칸, test_difficulty_stats가 막는다).
## 정예·중간·우두머리(EnemyData.is_elite·is_boss)에만 걸린다 — 잡몹은 그대로. 원본 .tres는 안 바뀌고 사본에 (DifficultyStats).

## 이 줄이 걸리는 전장 id (빈 칸 = 따로 적힌 전장이 없을 때의 기본).
@export var stage_id: StringName = &""
## 정예·중간·우두머리의 모든 공격 피해(바탕·패턴·단계·이어치기)와 몸 피해 배율.
@export var elite_damage_mult: float = 1.0
## 우두머리(is_boss) 체력 배율 (영웅별 보스 체력 BossHpScale·지도 단계 DifficultyCurve와 곱).
@export var boss_hp_mult: float = 1.0


func is_identity() -> bool:
	return is_equal_approx(elite_damage_mult, 1.0) and is_equal_approx(boss_hp_mult, 1.0)
