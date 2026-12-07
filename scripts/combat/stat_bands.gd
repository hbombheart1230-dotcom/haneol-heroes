class_name StatBands
extends RefCounted
## 적 능력치 배율 (EnemyStatBands, data/difficulty/stat_bands.tres)을 적 데이터 사본에 입힌다 — 원본 .tres는 그대로.
## StageApply.difficulty가 난이도 곡선(DifficultyCurve.scaled) 뒤에 부른다: 졸병 표·중간 우두머리·우두머리·물결마다 나오는 적 모두.
## 배율이 모두 1이면 원본을 그대로 돌려준다 (줄 없는 표 = 게임 그대로).
## 공속: 공격 사이 쉬는 시간(cooldown) ÷ 배율 — 예고·회복은 안 건드림. 공격력: 닿기·예고 공격 피해 + 큰 한 방(meta band_damage).
## 광폭 줄(FRENZY): 우두머리 광폭 사본(BossFrenzyData)의 쿨타임 배율 ÷ 공속, damage_mult × 공격력.

const DEFAULT := preload("res://data/difficulty/stat_bands.tres")
## 시험·측정용으로 갈아 끼울 수 있다 (null = DEFAULT).
static var table: EnemyStatBands = null


static func bands() -> EnemyStatBands:
	return table if table else DEFAULT


static func tier_of(e: EnemyData) -> StatBandRow.Tier:
	if e.is_boss:
		return StatBandRow.Tier.BOSS
	if e.boss_feel:
		return StatBandRow.Tier.MID
	if e.is_elite:
		return StatBandRow.Tier.ELITE
	return StatBandRow.Tier.GRUNT


## 전장 stage, 고른 난이도 difficulty(0 보통·1 어려움·2 지옥)의 배율을 입힌 사본.
static func scaled(e: EnemyData, stage: StringName, difficulty: int) -> EnemyData:
	if e == null:
		return e
	var b := bands()
	var t := tier_of(e)
	var m := b.mult(stage, difficulty, t)
	var fz := b.mult(stage, difficulty, StatBandRow.Tier.FRENZY) if t == StatBandRow.Tier.BOSS else {}
	var frenzy_on := not fz.is_empty() and not EnemyStatBands.is_one(fz) and e.boss_feel and e.boss_feel.frenzy
	if EnemyStatBands.is_one(m) and not frenzy_on:
		return e
	var c := e.duplicate() as EnemyData
	c.set_meta(&"hp_base", e.get_meta(&"hp_base", e.max_hp))  # 배율 전 체력 (HomeSummonRules.hp_factor)
	c.max_hp = maxi(1, roundi(e.max_hp * m["hp"]))
	c.contact_damage = roundi(e.contact_damage * m["damage"])
	c.move_speed = e.move_speed * m["move"]
	var done := {}
	c.attack = _atk(e.attack, m, done)
	c.patterns = _list(e.patterns, m, done)
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		var pc := ph.duplicate() as BossPhaseData
		pc.patterns = _list(ph.patterns, m, done)
		phases.append(pc)
	c.phases = phases
	if e.behaviour and (e.behaviour.attack or not e.behaviour.patterns.is_empty()):  # 무리 동작의 공격도 (난이도 곡선은 안 곱하던 곳)
		var bh := e.behaviour.duplicate() as EnemyBehaviourData
		bh.attack = _atk(e.behaviour.attack, m, done)
		bh.patterns = _list(e.behaviour.patterns, m, done)
		c.behaviour = bh
	if frenzy_on:
		var feel := e.boss_feel.duplicate() as BossFeelData
		var f := e.boss_feel.frenzy.duplicate() as BossFrenzyData
		f.cooldown_mult /= fz["attack_speed"]
		if f.cooldown_mult_normal >= 0.0:
			f.cooldown_mult_normal /= fz["attack_speed"]
		f.damage_mult *= fz["damage"]
		feel.frenzy = f
		c.boss_feel = feel
	return c


static func _list(src: Array[EnemyAttackData], m: Dictionary, done: Dictionary) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for p in src:
		out.append(_atk(p, m, done))
	return out


## 공격 사본 (이어치기까지, 같은 공격은 같은 사본).
static func _atk(a: EnemyAttackData, m: Dictionary, done: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	c.set_meta(&"damage_base", a.get_meta(&"damage_base", a.damage))  # 큰 한 방 문턱은 배율 전 피해로
	c.damage = roundi(a.damage * m["damage"])
	c.set_meta(&"band_damage", float(a.get_meta(&"band_damage", 1.0)) * m["damage"])
	c.cooldown = a.cooldown / maxf(m["attack_speed"], 0.01)
	c.follow_up = _atk(a.follow_up, m, done)
	return c
