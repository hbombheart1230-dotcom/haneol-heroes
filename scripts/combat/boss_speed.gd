class_name BossSpeed
extends RefCounted
## 대장 빠르기 (12-17 사용자 '전체 대장 대상으로 보통 빠르게 아주 빠르게'): 모든 우두머리 데이터 사본에 와키 설정의
## 빠르기 숫자만 건다 — 보통 = 와키 '지금', 빠르게 = '빠름', 아주 빠르게 = '아주 빠름' (걷기·쫓기 speed_mult, 두 속도 BossModeTempo:
## 예고·쉬는 틈·회복). 틀·필살·불러내기 수는 그대로. 원본 .tres는 건드리지 않는다.
## StageApply·시뮬(SimBuild)이 BossModePick 바로 뒤(기술 뽑기 전)에 부른다 — 20.10 와키 '아주 빠름'과 같은 자리·같은 값.

const PATH := "res://data/combat/boss_speed.tres"

## 시험용: 다른 묶음.
static var set_override: BossSpeedSet = null


static func speed_set() -> BossSpeedSet:
	if set_override:
		return set_override
	return load(PATH) as BossSpeedSet if ResourceLoader.exists(PATH) else null


## 광폭 전 단계: 시뮬 짝 측정은 HH_BOSS_SPEED_PRE (없으면 HH_BOSS_SPEED)=<id: now|fast|vfast>, 시험판은 스위치 차례, 아니면 pick.
static func chosen(s: BossSpeedSet = null) -> BossModeData:
	if s == null:
		s = speed_set()
	if s == null:
		return null
	return _level(s, "HH_BOSS_SPEED_PRE", s.toggle_id, s.pick)


## 광폭 후 단계 (사용자 12-20 '광폭후 아주 빠르게'): HH_BOSS_SPEED_POST (없으면 HH_BOSS_SPEED), 스위치 toggle_after, 아니면 pick_after.
## pick_after가 없으면 광폭 전과 같음.
static func chosen_after(s: BossSpeedSet = null) -> BossModeData:
	if s == null:
		s = speed_set()
	if s == null:
		return null
	return _level(s, "HH_BOSS_SPEED_POST", s.toggle_after, s.pick_after if s.pick_after else s.pick)


static func _level(s: BossSpeedSet, env_key: String, toggle: StringName, fallback: BossModeData) -> BossModeData:
	var env := ""
	if OS.is_debug_build():
		env = OS.get_environment(env_key)
		if env == "":
			env = OS.get_environment("HH_BOSS_SPEED")
	if env != "":
		for l in s.levels:
			if l and String(l.id) == env:
				return l
	if toggle != &"" and TestToggles.enabled():
		for it in TestToggles.items():
			if StringName(String(it.get("id", ""))) == toggle:
				var i := TestToggles.chosen(it)
				return s.levels[i] if i < s.levels.size() else fallback
	return fallback


## 우두머리면 광폭 전 단계를 건 사본 (광폭 후 단계가 다르면 BossSpeedAfter 표시도), 아니면 그대로.
static func apply(e: EnemyData) -> EnemyData:
	if e == null or not e.is_boss:
		return e
	var pre := chosen()
	var post := chosen_after()
	var done := {}
	var c := with_speed(e, pre, done)
	if post and post != pre:
		if c == e:
			c = e.duplicate() as EnemyData
		BossSpeedAfter.prepare(c, e, pre, post, done)
	return c


## 순수 로직: e에 설정 m의 빠르기(speed_mult·tempo)만 건 사본 (그대로면 e 그대로). 틀·필살은 건드리지 않는다.
## done: 원본 공격 → 다시 짠 사본 (BossModeTempo.shape가 채운다).
static func with_speed(e: EnemyData, m: BossModeData, done: Dictionary = {}) -> EnemyData:
	if e == null or m == null or (is_equal_approx(m.speed_mult, 1.0) and not m.tempo_on):
		return e
	var c := e.duplicate() as EnemyData
	c.move_speed = e.move_speed * m.speed_mult
	if e.boss_feel:
		c.boss_feel = e.boss_feel.duplicate() as BossFeelData
		c.boss_feel.chase_speed = e.boss_feel.chase_speed * m.speed_mult
	if m.tempo_on:
		BossModeTempo.shape(c, m, done)
	return c
