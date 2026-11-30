class_name EnemyReactData
extends Resource
## 적 맞고 날아가고 쓰러지는 반응 안 (feel_program 5-1·6·6-1). 비교용 값 묶음이다.
## feel_overrides: CombatFeelData 속성 이름 → 값 (launch_*·kill_*·mark_time 등)을 덮어쓴다.
## 합치기 전에는 gif 비교용으로만 쓰이고, 사용자가 고르면 값을 combat_feel.tres로 옮긴다.

@export var label: String = ""
@export var feel_overrides: Dictionary = {}
## 병사 데이터(EnemyData)에 덮어쓸 값 (death_hold = 0이면 쓰러지지 않고 날아간다).
@export var enemy_overrides: Dictionary = {}
## 모든 넉백 세기 배율 (Enemy.apply_knockback), 감쇠 배율 (작을수록 멀리·오래 미끄러짐).
@export var knock_mult: float = 1.0
@export var knock_damping_mult: float = 1.0


## 공통 수치(feel)에 덮어쓴다. 없는 속성 이름은 건너뛰고 이름을 돌려준다.
func apply_to(feel: CombatFeelData) -> PackedStringArray:
	var missing := PackedStringArray()
	for k in feel_overrides:
		if k in feel:
			feel.set(k, feel_overrides[k])
		else:
			missing.append(String(k))
	return missing


func apply_to_enemy(d: EnemyData) -> void:
	for k in enemy_overrides:
		if k in d:
			d.set(k, enemy_overrides[k])
