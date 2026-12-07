class_name EnemyStatBands
extends Resource
## 적 능력치 배율 표 (data/difficulty/stat_bands.tres): 전장 × 난이도 × 적 등급 → 체력·공격력·이동·공속 배율.
## 수치는 여기에만 (코드에 박지 않음). 줄이 없으면 모두 1 = 게임 그대로. 적용은 StatBands (사본만).

@export var rows: Array[StatBandRow] = []


## 맞는 줄을 모두 곱한 배율 {hp, damage, move, attack_speed}.
func mult(stage: StringName, difficulty: int, tier: StatBandRow.Tier) -> Dictionary:
	var m := {"hp": 1.0, "damage": 1.0, "move": 1.0, "attack_speed": 1.0}
	for r in rows:
		if r and r.matches(stage, difficulty, tier):
			m["hp"] *= r.hp
			m["damage"] *= r.damage
			m["move"] *= r.move
			m["attack_speed"] *= r.attack_speed
	return m


static func is_one(m: Dictionary) -> bool:
	for k in m:
		if not is_equal_approx(float(m[k]), 1.0):
			return false
	return true
