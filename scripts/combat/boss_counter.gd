class_name BossCounter
extends RefCounted
## 우두머리 카운터 신호 (BossCounterData). BossStaging이 매 틱 tick: counter_cue 공격의 예고가 시작되면 금빛 창을 열고
## (몸 번쩍·영웅 반격 단추 열기), SkillContext.hit이 on_skill_hit: 창 안에 반격 기술이 맞으면 무력화 게이지 크게 + 휘청.

const DATA := preload("res://data/combat/boss_counter.tres")
## 금빛 창이 끝나는 판 시각 (EnemyAttack.now_sec).
const UNTIL := &"boss_counter_until"
## 몸 번쩍만 하는 창이 끝나는 판 시각 (flash).
const GLOW_UNTIL := &"boss_counter_glow_until"
## 마지막으로 본 예고 번호 (같은 예고에 두 번 열지 않게).
const SERIAL := &"boss_counter_serial"
## 창 안에 반격을 낸 뒤 그 반격이 닿기를 기다리는 판 시각 (반격은 순간이동·휘두름이라 창이 닫힌 뒤에 닿을 수 있다).
const ARMED := &"boss_counter_armed"
## 반격을 낸 뒤 이만큼(초) 안에 닿은 기술이 '받아침'.
const ARM_TIME := 1.0
## 덮치기가 내려앉은 뒤 이 안에(초) 신호를 연다 (같은 덮치기에 한 번).
const LAND_WINDOW := 0.2
## 지옥: 받아치기 몸빛이 꺼지고 치기 직전 번쩍임까지의 틈 (초).
const FLASH_GAP := 0.08
## 성공한 반격 수 (시험·시뮬 기록), 열린 창 수.
const HITS := &"boss_counters"
const CUES := &"boss_counter_cues"
## 마지막으로 받아치기 휘청을 건 판 시각 (min_interval: 이 뒤 그만큼은 받아쳐도 휘청 없이 게이지만 깎는다).
const LAST_REEL := &"boss_counter_last_reel"


static func open_now(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 지금이 신호를 열 때인가 (순수): 예고 시작. 뛰어 덮치기(leap)는 떠 있는 동안 맞지 않으니, 피했으면 내려앉은 바로 뒤 (오이당 이어치기 끝, 12-24).
static func cue_time(a: EnemyAttack) -> bool:
	if a.data == null or not a.data.counter_cue:
		return false
	if a.data.leap:
		return a.state == EnemyAttack.State.RECOVER and a.since_strike() < LAND_WINDOW and not a.last_hit
	return a.state == EnemyAttack.State.WINDUP


## 매 틱 (BossStaging): 금빛 창 열기.
static func tick(e: Enemy, sp: EnemySpawner, d: BossCounterData = DATA) -> void:
	var a := e.attack if e else null
	if a == null or not cue_time(a):
		return
	if int(e.get_meta(SERIAL, -1)) == a.windup_serial:
		return
	e.set_meta(SERIAL, a.windup_serial)
	e.set_meta(UNTIL, EnemyAttack.now_sec() + d.window)
	e.set_meta(CUES, int(e.get_meta(CUES, 0)) + 1)
	var p := MetaRef.valid(sp.target if sp else null) as Node
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.open_counter(d.window)


## 다른 반격 창(필살 답·기꺾 창)이 열렸다: 몸 번쩍만 secs초 (겉모습만 — 받아침 판정은 그쪽이 한다).
static func flash(e: Enemy, secs: float) -> void:
	e.set_meta(GLOW_UNTIL, EnemyAttack.now_sec() + secs)


## 영웅이 반격을 냈다 (SkillCaster.cast COUNTER): 금빛 창이 열린 우두머리를 ARM_TIME초 '받아칠 수 있음'으로.
static func on_counter_cast(enemies: Array) -> void:
	for n in enemies:
		var e := n as Enemy
		if e and open_now(e):
			e.set_meta(ARMED, EnemyAttack.now_sec() + ARM_TIME)


## 기술이 en에 맞았다 (SkillContext.hit). 창 안에 낸 반격이 닿았으면 무력화 게이지 크게 + 휘청 (한 번).
static func on_skill_hit(en: Enemy, _skill: SkillDef, player: Player, d: BossCounterData = DATA) -> void:
	if player == null or en == null or not is_instance_valid(en) or EnemyAttack.now_sec() >= float(en.get_meta(ARMED, -INF)):
		return
	en.remove_meta(ARMED)
	en.remove_meta(UNTIL)
	en.set_meta(HITS, int(en.get_meta(HITS, 0)) + 1)
	if BossBreak.applies(en):
		BossBreak.chip(en, d.chip_frac * en.poise.gauge_max * BossBreak.hit_mult(en))
	var now := EnemyAttack.now_sec()
	if not BossBreak.broken(en) and now - float(en.get_meta(LAST_REEL, -INF)) >= d.min_interval:  # 휘청 사슬 막기
		if BossReel.reel(en, d.reel):
			en.set_meta(LAST_REEL, now)
	var fb := Feedback.instance
	if fb and fb.fx:
		fb.fx.add_label(en.global_position + Vector2(0, -en.body_radius * EnemySprite.look(en) * 2.2), "받아쳤다!", d.color)


## 몸 번쩍 배율 (EnemySprite.flash_color, 창 동안만). 아니면 흰색(그대로).
static func glow(e: Enemy, d: BossCounterData = DATA) -> Color:
	return d.body_glow if (open_now(e) and not flash_near(e)) or other_glow(e) else Color.WHITE


## 다른 반격 창(필살 답·기꺾 창)의 몸 번쩍 중인가.
static func other_glow(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(GLOW_UNTIL, -INF))


## 지옥 (12-25): 받아치기 신호와 치기 직전 번쩍임이 붙으면 창이 아직 열린 것으로 읽힌다 → 번쩍임 FLASH_GAP초 전에 몸빛을 먼저 끈다 (받아침 판정·단추 테는 그대로).
static func flash_near(e: Enemy) -> bool:
	var ts := TellShowData.get_default()
	return e.attack != null and ts.no_floor(e.difficulty_mode) and e.attack.is_flashing(ts.flash_time + FLASH_GAP)


## 지옥: 필살 답·기꺾 창의 몸빛은 그 창이 곧 답이라 그쪽이 이긴다 (치기 직전 번쩍임·떨림을 가린다 — 진짜와 헛돌진이 번쩍임으로 갈리지 않게).
static func covers_flash(e: Enemy) -> bool:
	return TellShowData.get_default().no_floor(e.difficulty_mode) and other_glow(e)
