class_name BossModePick
extends RefCounted
## 와키자카 설정 (12-10 '지금 / 빠름 / 아주 빠름' → 12-14 아주 빠름으로 통일): 판 시작에 우두머리 데이터 사본에 묶음의 pick(BossModeData)을 건다.
## StageApply·시뮬(SimBuild)이 무작위 기술 뽑기 전에 부른다. 지금·빠름 자료는 시험·틀 비교용으로 남아 있다.
## 원본 .tres는 건드리지 않는다.

const PATH := "res://data/enemies/waki/waki_modes.tres"

## 시험용: 다른 묶음.
static var set_override: BossModeSet = null


static func mode_set() -> BossModeSet:
	if set_override:
		return set_override
	return load(PATH) as BossModeSet if ResourceLoader.exists(PATH) else null


## 고른 설정 = 묶음의 pick (아주 빠름). 시험판·출시·시뮬 모두 같다 (사용자 12-14 '추천': 아주 빠름으로 통일, 스위치·HH_WAKI_MODE 뺌).
static func chosen(s: BossModeSet) -> BossModeData:
	return s.pick if s else null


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
