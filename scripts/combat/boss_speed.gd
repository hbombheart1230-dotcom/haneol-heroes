class_name BossSpeed
extends RefCounted
## 대장 빠르기 (12-17, 12-20 아주 빠름으로 확정): 모든 우두머리 데이터 사본에 와키 설정 '아주 빠름'의
## 빠르기 숫자만 건다 (걷기·쫓기 speed_mult, 두 속도 BossModeTempo: 예고·쉬는 틈·회복). 틀·필살·불러내기 수는 그대로. 원본 .tres는 건드리지 않는다.
## StageApply·시뮬(SimBuild)이 BossModePick 바로 뒤(기술 뽑기 전)에 부른다 — 20.10 와키 '아주 빠름'과 같은 자리·같은 값.

const PATH := "res://data/combat/boss_speed.tres"

## 시험용: 다른 묶음.
static var set_override: BossSpeedSet = null


static func speed_set() -> BossSpeedSet:
	if set_override:
		return set_override
	return load(PATH) as BossSpeedSet if ResourceLoader.exists(PATH) else null


## 고른 단계 (pick, 아주 빠름).
static func chosen(s: BossSpeedSet = null) -> BossModeData:
	if s == null:
		s = speed_set()
	return s.pick if s else null


## 우두머리면 고른 단계를 건 사본, 아니면 그대로.
static func apply(e: EnemyData) -> EnemyData:
	if e == null or not e.is_boss:
		return e
	return with_speed(e, chosen())


## 순수 로직: e에 설정 m의 빠르기(speed_mult·tempo)만 건 사본 (그대로면 e 그대로). 틀·필살은 건드리지 않는다.
static func with_speed(e: EnemyData, m: BossModeData) -> EnemyData:
	if e == null or m == null or (is_equal_approx(m.speed_mult, 1.0) and not m.tempo_on):
		return e
	var c := e.duplicate() as EnemyData
	c.move_speed = e.move_speed * m.speed_mult
	if e.boss_feel:
		c.boss_feel = e.boss_feel.duplicate() as BossFeelData
		c.boss_feel.chase_speed = e.boss_feel.chase_speed * m.speed_mult
	if m.tempo_on:
		BossModeTempo.shape(c, m)
	return c
