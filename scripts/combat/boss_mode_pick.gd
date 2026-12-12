class_name BossModePick
extends RefCounted
## 와키자카 시험 설정 (12-10 '지금 / 빠름 / 아주 빠름'): 판 시작에 우두머리 데이터 사본에 고른 설정(BossModeData)을 건다.
## StageApply·시뮬(SimBuild)이 무작위 기술 뽑기 전에 부른다. 고르기: HH_WAKI_MODE(시뮬) → 묶음의 pick (시험 화면이 바꿈, 기본 빠름).
## 원본 .tres는 건드리지 않는다.

const PATH := "res://data/enemies/waki/waki_modes.tres"

## 시험용: 다른 묶음.
static var set_override: BossModeSet = null


static func mode_set() -> BossModeSet:
	if set_override:
		return set_override
	return load(PATH) as BossModeSet if ResourceLoader.exists(PATH) else null


const ENV_UNSET := "<env>"  # 넘기지 않음 → 출시 문 뒤에서 HH_WAKI_MODE를 읽는다


## 지금 고른 설정 (시뮬 스위치가 먼저). env를 안 넘기면 출시 문을 지난 뒤에만 환경 변수를 읽는다 (Codex 192d).
## debug: 시험만 넘긴다 (출시 갈래 시험, 기본 = 이 빌드).
static func chosen(s: BossModeSet, env: String = ENV_UNSET, debug: bool = OS.is_debug_build()) -> BossModeData:
	if s == null:
		return null
	if not debug:  # 출시 빌드: 시험 고르기·환경 변수·도구 force 없이 → 19.2 그대로 (검토 12-10, Codex 192b2·192d2)
		for m in s.modes:
			if m and m.id == &"now":
				return m
	if env == ENV_UNSET:
		env = OS.get_environment("HH_WAKI_MODE")
		if env == "" and DisplayServer.get_name() == "headless":
			env = "now"  # 시험·시뮬은 기본값 고정: 시험 고르기(디버그 스위치)로 흔들리지 않게 (19.2.1, 메인 12-13). 비교하려면 HH_WAKI_MODE로
	if env != "":
		for m in s.modes:
			if m and String(m.id) == env:
				return m
	return s.pick


## 이 우두머리면 고른 설정을 건 사본, 아니면 그대로.
static func apply(e: EnemyData) -> EnemyData:
	var s := mode_set()
	if e == null or s == null or e.id != s.boss_id:
		return e
	return with_mode(e, chosen(s))


## 순수 로직: e에 설정 m을 건 사본 (건드릴 것이 없으면 e 그대로).
static func with_mode(e: EnemyData, m: BossModeData) -> EnemyData:
	if m == null or (m.big_beat == null and m.frame == null and is_equal_approx(m.speed_mult, 1.0) and not m.tempo_on):
		return e
	var c := e.duplicate() as EnemyData
	c.move_speed = e.move_speed * m.speed_mult
	if e.boss_feel:
		c.boss_feel = e.boss_feel.duplicate() as BossFeelData
		c.boss_feel.chase_speed = e.boss_feel.chase_speed * m.speed_mult
		if m.big_beat:
			c.boss_feel.big_beat = m.big_beat
		if m.frame:
			c.boss_feel.frame = m.frame
	if m.tempo_on:
		BossModeTempo.shape(c, m)
	return c
