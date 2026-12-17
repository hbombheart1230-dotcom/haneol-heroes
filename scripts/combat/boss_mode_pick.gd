class_name BossModePick
extends RefCounted
## 와키자카 설정 (12-10 '지금 / 빠름 / 아주 빠름' → 12-14 아주 빠름으로 통일): 판 시작에 우두머리 데이터 사본에 묶음의 pick(BossModeData)을 건다.
## StageApply·시뮬(SimBuild)이 무작위 기술 뽑기 전에 부른다. 지금·빠름 자료는 시험·틀 비교용으로 남아 있다.
## 원본 .tres는 건드리지 않는다.

const PATH := "res://data/enemies/waki/waki_modes.tres"
## 다른 우두머리 설정 묶음 (12-17 대장 압박 시험): <우두머리 id>.tres (boss_id가 같아야 건다).
const DIR := "res://data/enemies/boss_modes/"

## 시험용: 다른 묶음.
static var set_override: BossModeSet = null


static func mode_set() -> BossModeSet:
	if set_override:
		return set_override
	return load(PATH) as BossModeSet if ResourceLoader.exists(PATH) else null


## 이 우두머리의 묶음: 와키자카 묶음(PATH) 또는 DIR/<id>.tres. 없으면 null.
static func set_for(id: StringName) -> BossModeSet:
	var s := mode_set()
	if s and s.boss_id == id:
		return s
	if set_override:
		return null
	var p := DIR + String(id) + ".tres"
	var o := load(p) as BossModeSet if ResourceLoader.exists(p) else null
	return o if o and o.boss_id == id else null


## 고른 설정 = 묶음의 pick (와키자카: 아주 빠름. 사용자 12-14 '추천': 아주 빠름으로 통일).
## 묶음에 toggle_id가 있으면 시험판에서 그 스위치 차례의 modes[차례] (12-17 대장 압박 시험).
static func chosen(s: BossModeSet) -> BossModeData:
	if s == null:
		return null
	var env := OS.get_environment("HH_BOSS_MODE") if OS.is_debug_build() else ""  # 시뮬 짝 측정: 설정 id로 고름
	if env != "":
		for m in s.modes:
			if m and String(m.id) == env:
				return m
	if s.toggle_id != &"" and TestToggles.enabled():
		for it in TestToggles.items():
			if StringName(String(it.get("id", ""))) == s.toggle_id:
				var i := TestToggles.chosen(it)
				return s.modes[i] if i < s.modes.size() else s.pick
	return s.pick


## 이 우두머리면 고른 설정을 건 사본, 아니면 그대로.
static func apply(e: EnemyData) -> EnemyData:
	if e == null:
		return e
	var s := set_for(e.id)
	return with_mode(e, chosen(s)) if s else e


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
