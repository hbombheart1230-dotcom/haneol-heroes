class_name BigHit
extends RefCounted
## 큰 한 방 (BigHitData, 사용자 "맞으면 죽는다" 2026-12-01): 우두머리·중간 우두머리·정예의 예고 공격 가운데
## 피해 min_damage 이상인 것은 영웅 최대 체력 × 난이도 띠(바닥~꼭대기, 피해가 클수록 꼭대기 쪽)로 친다.
## 판 안에서 최대 체력을 올리는 패가 없어 영웅 최대 체력 = 경지 15 무렵 최대 체력 (메인 기준).
## EnemySetup이 그런 적의 EnemyAttack.hit_damage에 건다 — EnemyAttack.strike·BossMark(떨어진 자리·옆 띠)가 부른다.

const DATA := preload("res://data/combat/big_hit.tres")


## 이 적이 큰 한 방을 치는 적인지 (우두머리·중간 우두머리·정예).
static func applies_to(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.is_boss or e.data.boss_feel != null or e.data.is_elite)


## 큰 한 방 대상 공격인지 (적 종류와 무관한 공격 쪽 조건: 사격이 아니고 배율 전 피해가 문턱 이상). 사임당 매화 회복이 본다.
static func is_big(d: EnemyAttackData, data: BigHitData = DATA) -> bool:
	return d != null and data != null and d.kind != EnemyAttackData.Kind.SHOOT 		and int(d.get_meta(&"damage_base", d.damage)) >= data.min_damage


## 이 공격이 영웅 p에게 줄 피해. 큰 한 방이 아니거나 영웅이 없으면 데이터 피해 그대로.
static func damage(e: Enemy, d: EnemyAttackData, p: Player, data: BigHitData = DATA) -> int:
	if d == null:
		return 0
	if d.has_meta(CommanderKit.FRAC) and p != null and p.health != null and applies_to(e):  # 적장 두 속도 (CommanderThreatData): 정한 몫 그대로
		var lv := (e.get_parent() as EnemySpawner).difficulty_mode if is_instance_valid(e) and e.get_parent() is EnemySpawner else 0
		var f := CommanderThreatData.frac_at(d.get_meta(CommanderKit.FRAC), lv) * float(d.get_meta(&"band_damage", 1.0))
		return maxi(roundi(p.health.max * f), 1)
	var base: int = d.get_meta(&"damage_base", d.damage)  # 난이도 단계 배율 전 피해 (DifficultyCurve): 단계가 작은 공격을 문턱 위로 올리지 않게 (독립 검토 2075b127)
	if data == null or p == null or p.health == null or base < data.min_damage \
			or d.kind == EnemyAttackData.Kind.SHOOT or not applies_to(e):
		return d.damage
	var sp := e.get_parent() as EnemySpawner if is_instance_valid(e) else null
	var level := sp.difficulty_mode if sp else 0
	var t := clampf(float(base - data.min_damage) / maxf(float(data.top_damage - data.min_damage), 1.0), 0.0, 1.0)
	var frac := lerpf(_at(data.frac_low_by_level, level), _at(data.frac_high_by_level, level), t)
	frac *= float(d.get_meta(&"band_damage", 1.0))  # 능력치 배율 공격력 (StatBands): 큰 한 방도 같이
	return maxi(d.damage, roundi(p.health.max * frac))  # 데이터 피해보다 약해지지는 않는다


static func _at(arr: PackedFloat32Array, level: int) -> float:
	if arr.is_empty():
		return 0.0
	return arr[clampi(level, 0, arr.size() - 1)]
