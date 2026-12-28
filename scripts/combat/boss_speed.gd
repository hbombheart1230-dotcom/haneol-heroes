class_name BossSpeed
extends RefCounted
## 대장 빠르기 (12-17 사용자 '전체 대장 대상으로 보통 빠르게 아주 빠르게'): 판 시작에 모든 우두머리 데이터 사본에
## 고른 BossSpeedData를 건다 — 걷기·쫓기, 공격(목록·단계·이어치기) 예고·회복·쉬는 틈. 원본 .tres는 건드리지 않는다.
## StageApply·시뮬(SimBuild)이 무작위 기술 뽑기·난이도판(BossLevels) 뒤에 불러 뽑힌 기술까지 같이 빨라진다.
## 필살(큰 박자 사슬, boss_feel.big_beat)·불러내기 수는 그대로. 12-21 사용자 '되돌려': 이 곱하기 방식(581b4994)으로 되돌림 + 따라붙는 내닫기도 걷기 배율.

const PATH := "res://data/combat/boss_speed.tres"

const TUNE_PATH := "res://data/combat/boss_tune.tres"

## 시험용: 다른 묶음.
static var set_override: BossSpeedSet = null
## 시험용: 다른 대장 맞추기 표 (빈 표 = 맞추기 끔).
static var tune_override: BossTuneTable = null


static func speed_set() -> BossSpeedSet:
	if set_override:
		return set_override
	return load(PATH) as BossSpeedSet if ResourceLoader.exists(PATH) else null


## 광폭 전 단계: 시뮬은 HH_BOSS_SPEED_PRE (없으면 HH_BOSS_SPEED)=<id>, 시험판은 스위치 '광폭 전 빠르기' 차례, 아니면 pick (보통).
static func chosen(s: BossSpeedSet = null) -> BossSpeedData:
	if s == null:
		s = speed_set()
	if s == null:
		return null
	return _level(s, ["HH_BOSS_SPEED_PRE", "HH_BOSS_SPEED"], s.toggle_id, s.pick)


## 광폭 뒤 단계 (12-22 스위치 '광폭 뒤 빠르기', 기본 몰아침 — 광폭 뒤 전용 단계): 시뮬은 HH_BOSS_SPEED_POST, 스위치 toggle_after,
## 아니면 pick_after (없으면 광폭 전과 같음).
static func chosen_after(s: BossSpeedSet = null) -> BossSpeedData:
	if s == null:
		s = speed_set()
	if s == null:
		return null
	return _level(s, ["HH_BOSS_SPEED_POST"], s.toggle_after, s.pick_after if s.pick_after else chosen(s))


static func _level(s: BossSpeedSet, envs: Array, toggle: StringName, fallback: BossSpeedData) -> BossSpeedData:
	if OS.is_debug_build():
		for k in envs:
			var env := OS.get_environment(k)
			if env == "":
				continue
			for l in s.levels:
				if l and String(l.id) == env:
					return l
	if toggle != &"" and TestToggles.enabled():
		for it in TestToggles.items():
			if StringName(String(it.get("id", ""))) == toggle:
				var i := TestToggles.chosen(it)
				return s.levels[i] if i < s.levels.size() else fallback
	return fallback


## 대장 맞추기 표 (BossTuneTable, 12-22).
static func tune_table() -> BossTuneTable:
	if tune_override:
		return tune_override
	return load(TUNE_PATH) as BossTuneTable if ResourceLoader.exists(TUNE_PATH) else null


## 이 우두머리의 맞추기 곱 (없으면 null).
static func tune_of(e: EnemyData) -> BossSpeedData:
	var t := tune_table()
	return t.of(e.id) if t and e else null


## 우두머리면 대장 맞추기 곱(12-22) 뒤 광폭 전 단계를 건 사본, 아니면 그대로. 광폭 뒤 단계가 다르면
## 같은 맞추기 사본에서 뒤 단계 값도 셈해 공격마다 표시 (BossSpeedAfter — 광폭 때 그 값으로 옮김).
static func apply(e: EnemyData) -> EnemyData:
	if e == null or not e.is_boss:
		return e
	var t := with_speed(e, tune_of(e), {}, false, true)
	var pre := chosen()
	var post := chosen_after()
	if post == null or post == pre:
		return with_speed(t, pre)
	var pre_done := {}
	var post_done := {}
	var c := with_speed(t, pre, pre_done, true)
	with_speed(t, post, post_done, true)
	BossSpeedAfter.mark(c, pre_done, post_done, post.move_mult / maxf(pre.move_mult if pre else 1.0, 0.01))
	return c


## 순수 로직: e에 단계 v를 건 사본 (보통이면 e 그대로, force면 보통도 사본). done = 원본 공격 → 사본.
## open = 대장 맞추기 곱에서만: 공정한 이어치기의 끝 빈틈(EnemyAttackData.keeps_opening)은 안 곱한다. 빠르기 단계(빠르게·광폭 몰아침)는 그대로 줄인다.
static func with_speed(e: EnemyData, v: BossSpeedData, done: Dictionary = {}, force := false, open := false) -> EnemyData:
	if e == null or v == null or (v.plain() and not force):
		return e
	var c := e.duplicate() as EnemyData
	c.move_speed = e.move_speed * v.move_mult
	var fr: BossFrameData = null
	if e.boss_feel:
		c.boss_feel = e.boss_feel.duplicate() as BossFeelData
		c.boss_feel.chase_speed = e.boss_feel.chase_speed * v.move_mult
		if e.boss_feel.chase_dash and not is_equal_approx(v.move_mult, 1.0):  # 따라붙는 내닫기도 걷기 배율 (12-21: 900px/초 고정이라 '빠르기 안 바뀜')
			c.boss_feel.chase_dash = e.boss_feel.chase_dash.duplicate() as ChaseDashData
			c.boss_feel.chase_dash.speed = e.boss_feel.chase_dash.speed * v.move_mult
		fr = e.boss_feel.frame
	var lo := Vector2(fr.read_min_windup, fr.chain_min_tell) if fr else Vector2(v.read_floor, v.chain_floor)
	var pats: Array[EnemyAttackData] = []
	for p in e.patterns:
		pats.append(_attack(p, v, lo, done, open))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		if ph == null:
			phases.append(null)
			continue
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for p in ph.patterns:
			pp.append(_attack(p, v, lo, done, open))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases
	return c


## 공격 하나에 단계 v를 건 사본 (목록 밖 공격, BossFrenzySwap). lo = 예고 바닥 (맨 공격, 몫 피해 수).
## level = 고른 난이도 (광폭 뒤 예고 바닥 EnemyAttackData.frenzy_tell, -1 = 바닥 없음).
## 대장 평타(표시 commander_basic)는 그대로 돌려준다 (예고 .70 정해 둔 값, 12-22).
static func attack_at(a: EnemyAttackData, v: BossSpeedData, lo: Vector2, level: int = -1) -> EnemyAttackData:
	if a and a.has_meta(BossFrenzySwap.BASIC):
		return a
	return _attack(a, v, lo, {}, false, level)


static func _attack(a: EnemyAttackData, v: BossSpeedData, lo: Vector2, done: Dictionary, open := false, level: int = -1) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	c.windup = windup(a.windup, v.windup_mult, lo.y if a.frame_hp_frac > 0.0 else lo.x)
	c.windup = maxf(c.windup, minf(a.windup, a.frenzy_tell(level)))
	AttackWaits.scale_into(c, a, v.recovery_mult, v.gap_mult, v.miss_mult)  # 회복·빗나간 회복·쿨·이어치기 틈 (12-22: 쿨만으론 간격에 안 닿음)
	if open and a.keeps_opening():
		c.recovery = a.recovery
		c.miss_recovery = a.miss_recovery
	c.follow_up = _attack(a.follow_up, v, lo, done, open, level)
	return c


## 순수 로직: 줄인 예고 — 바닥 floor 밑으로 줄이지 않고, 원래보다 늘이지 않는다 (원래가 바닥보다 짧으면 그대로).
static func windup(w: float, mult: float, floor_s: float) -> float:
	return minf(w, maxf(w * mult, floor_s))
