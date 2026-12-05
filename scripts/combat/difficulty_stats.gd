class_name DifficultyStats
extends RefCounted
## 고른 난이도의 수치 손잡이 (DifficultyData.stats, 지옥만 — 사용자 2026-12-07)를 적 데이터 사본에 입힌다.
## StageApply.difficulty가 우두머리·중간 우두머리·물결 정예 배율 뒤에 부른다. 잡몹·손잡이 없는 단계는 원본 그대로.


## 난이도 단계(0 보통·1 어려움·2 지옥)와 전장 id의 손잡이: 그 전장 줄 → 기본 줄(stage_id 빈 칸) → null.
static func for_stage(level: int, stage_id: StringName, list: DifficultyList = null) -> DifficultyStatsData:
	var l := list if list else DifficultyList.get_default()
	if l == null:
		return null
	var fallback: DifficultyStatsData = null
	for d in l.entries:
		if d == null or d.level != level:
			continue
		for s in d.stats:
			if s == null:
				continue
			if s.stage_id == stage_id and stage_id != &"":
				return s
			if s.stage_id == &"" and fallback == null:
				fallback = s
	return fallback


## 정예·우두머리 사본 (손잡이가 없거나 1이면·잡몹이면 원본 그대로).
static func scaled(e: EnemyData, s: DifficultyStatsData) -> EnemyData:
	if e == null or s == null or s.is_identity() or not (e.is_elite or e.is_boss):
		return e
	var c := e.duplicate() as EnemyData
	if e.is_boss and not is_equal_approx(s.boss_hp_mult, 1.0):
		c.set_meta(&"hp_base", e.get_meta(&"hp_base", e.max_hp))  # 배율 전 체력 (HomeSummonRules.hp_factor)
		c.max_hp = maxi(1, roundi(e.max_hp * s.boss_hp_mult))
	var k := s.elite_damage_mult
	if is_equal_approx(k, 1.0):
		return c
	c.contact_damage = roundi(e.contact_damage * k)
	var done := {}
	c.attack = _attack(e.attack, k, done)
	var pats: Array[EnemyAttackData] = []
	for p in e.patterns:
		pats.append(_attack(p, k, done))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for p in ph.patterns:
			pp.append(_attack(p, k, done))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases
	return c


## 공격 사본 (이어치기까지, 같은 고리는 같은 사본). damage_base는 배율 전 값 그대로 (큰 한 방 BigHit 문턱).
static func _attack(a: EnemyAttackData, k: float, done: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	c.set_meta(&"damage_base", a.get_meta(&"damage_base", a.damage))
	c.damage = roundi(a.damage * k)
	c.follow_up = _attack(a.follow_up, k, done)
	return c
