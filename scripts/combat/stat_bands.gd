class_name StatBands
extends RefCounted
## 적 능력치 배율 (EnemyStatBands, data/difficulty/stat_bands.tres)을 적 데이터 사본에 입힌다 — 원본 .tres는 그대로.
## StageApply.difficulty가 난이도 곡선(DifficultyCurve.scaled) 뒤에 부른다: 졸병 표·중간 우두머리·우두머리·물결마다 나오는 적 모두.
## 배율이 모두 1이면 원본을 그대로 돌려준다 (줄 없는 표 = 게임 그대로).
## 공속: 공격 사이 쉬는 시간(cooldown) ÷ 배율 — 예고·회복은 안 건드림. 공격력: 닿기·예고 공격 피해 + 큰 한 방(meta band_damage).
## 공격은 적 데이터 안 어디에 있든 (기본·패턴·단계·무리 동작의 답 공격·성질 버릇·잽·기운 깨우기) 같은 사본 규칙으로.
## 광폭 줄(FRENZY): 우두머리 광폭 사본(BossFrenzyData)의 쿨타임 배율 ÷ 공속, damage_mult × 공격력.
## 바닥값(광폭 gap_min 등)은 그대로 — 읽힘·때릴 틈 규칙 (test_boss_rhythm).

const DEFAULT := preload("res://data/difficulty/stat_bands.tres")
## 배율을 입힌 공격 표시 (only_new: 나중에 붙은 공격만 입힐 때 건너뜀).
const BAND := &"band_damage"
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
## only_new: 이미 배율을 받은 데이터에 나중에 붙은 공격만 (중간 우두머리 뽑기·성질 — EnemySpawner.spawn_elite). 체력·이동은 그대로.
## extra: 표에 더 곱할 배율 {"hp", "damage", "move"} (적장 사냥의 바퀴). 비면 표 그대로.
static func scaled(e: EnemyData, stage: StringName, difficulty: int, only_new := false, extra: Dictionary = {}) -> EnemyData:
	if e == null:
		return e
	var b := bands()
	var t := tier_of(e)
	var m := b.mult(stage, difficulty, t)
	if not extra.is_empty():
		m = m.duplicate()
		for k in extra:
			m[k] = float(m[k]) * float(extra[k])
	var fz := b.mult(stage, difficulty, StatBandRow.Tier.FRENZY) if t == StatBandRow.Tier.BOSS and not only_new else {}
	var frenzy_on := not fz.is_empty() and not EnemyStatBands.is_one(fz) and e.boss_feel and e.boss_feel.frenzy
	if EnemyStatBands.is_one(m) and not frenzy_on:
		return e
	var c := e.duplicate() as EnemyData
	if not only_new:
		c.set_meta(&"hp_base", e.get_meta(&"hp_base", e.max_hp))  # 배율 전 체력 (HomeSummonRules.hp_factor)
		c.max_hp = maxi(1, roundi(e.max_hp * m["hp"]))
		c.contact_damage = roundi(e.contact_damage * m["damage"])
		c.move_speed = e.move_speed * m["move"]
	var done := {}
	c.attack = _atk(e.attack, m, done, only_new)
	c.patterns = _list(e.patterns, m, done, only_new)
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		var pc := ph.duplicate() as BossPhaseData
		pc.patterns = _list(ph.patterns, m, done, only_new)
		phases.append(pc)
	c.phases = phases
	c.behaviour = _res(e.behaviour, m, done, only_new) as EnemyBehaviourData  # 무리 동작 공격·답 공격 (곡선은 안 곱하던 곳)
	c.aura = _res(e.aura, m, done, only_new) as EnemyAuraData  # 깨우기 공격
	var traits: Array[EnemyTraitData] = []
	for tr in e.traits:
		traits.append(_res(tr, m, done, only_new) as EnemyTraitData)  # 버릇 읽기 공격·잽
	c.traits = traits
	if e.boss_feel and not only_new:
		c.boss_feel = _feel(e.boss_feel, m, fz if frenzy_on else {})
	return c


## 우두머리 느낌 사본: 쫓는 속도(chase_speed) × 이동 (BossStaging.attach가 move_speed를 이 값으로 덮으니 여기서도 곱해야 먹음,
## 중간·정예 세션 12-08), 따라붙는 내닫기 닿기 피해 × 공격력, 광폭 줄. 바뀔 게 없으면 원본.
static func _feel(src: BossFeelData, m: Dictionary, fz: Dictionary) -> BossFeelData:
	var dash_hit: bool = src.chase_dash != null and src.chase_dash.contact_damage > 0 and not is_equal_approx(float(m["damage"]), 1.0)
	var chase: bool = src.chase_speed > 0.0 and not is_equal_approx(float(m["move"]), 1.0)
	var beat: bool = src.big_beat != null and src.big_beat.attack != null and not EnemyStatBands.is_one(m)
	if not dash_hit and not chase and fz.is_empty() and not beat:
		return src
	var feel := src.duplicate() as BossFeelData
	if chase:
		feel.chase_speed = src.chase_speed * m["move"]
	if dash_hit:
		var cd := src.chase_dash.duplicate() as ChaseDashData
		cd.contact_damage = roundi(src.chase_dash.contact_damage * m["damage"])
		feel.chase_dash = cd
	if beat:  # 큰 박자 사슬도 같은 배율 (피해·쉬는 시간)
		feel.big_beat = _res(src.big_beat, m, {}, false) as BigBeatData
	if not fz.is_empty() and src.frenzy:
		var f := src.frenzy.duplicate() as BossFrenzyData
		f.cooldown_mult /= fz["attack_speed"]
		if f.cooldown_mult_normal >= 0.0:
			f.cooldown_mult_normal /= fz["attack_speed"]
		f.damage_mult *= fz["damage"]
		feel.frenzy = f
	return feel


## 리소스 안의 공격 칸(EnemyAttackData 하나·배열)을 모두 사본으로. 바뀐 게 없으면 원본 그대로.
## 같은 사본 안의 공격은 같은 사본이라 (done) 답 공격 비교(MidAnswers._is_answer 등)가 그대로 맞는다.
static func _res(r: Resource, m: Dictionary, done: Dictionary, only_new: bool) -> Resource:
	if r == null:
		return null
	var c: Resource = null
	for p in r.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = r.get(p["name"])
		var nv: Variant = null
		if v is EnemyAttackData:
			nv = _atk(v, m, done, only_new)
		elif v is Array and not (v as Array).is_empty() and (v as Array)[0] is EnemyAttackData:
			var out: Array[EnemyAttackData] = []
			for a in v:
				out.append(_atk(a, m, done, only_new))
			nv = out
		if nv == null or (nv is EnemyAttackData and nv == v):
			continue
		if c == null:
			c = r.duplicate()
		c.set(p["name"], nv)
	return c if c else r


static func _list(src: Array[EnemyAttackData], m: Dictionary, done: Dictionary, only_new: bool) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for p in src:
		out.append(_atk(p, m, done, only_new))
	return out


## 공격 사본 (이어치기까지, 같은 공격은 같은 사본). only_new면 이미 배율을 받은 공격은 그대로.
static func _atk(a: EnemyAttackData, m: Dictionary, done: Dictionary, only_new := false) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	if only_new and a.has_meta(BAND):
		done[a] = a
		return a
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	c.set_meta(&"damage_base", a.get_meta(&"damage_base", a.damage))  # 큰 한 방 문턱은 배율 전 피해로
	c.damage = roundi(a.damage * m["damage"])
	c.set_meta(BAND, float(a.get_meta(BAND, 1.0)) * m["damage"])
	c.cooldown = a.cooldown / maxf(m["attack_speed"], 0.01)
	c.follow_up = _atk(a.follow_up, m, done, only_new)
	return c
