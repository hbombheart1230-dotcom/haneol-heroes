class_name BossCounter
extends RefCounted
## 우두머리 카운터 신호 (BossCounterData). BossStaging이 매 틱 tick: counter_cue 공격의 예고가 시작되면 금빛 창을 열고
## (고리·몸 번쩍·영웅 반격 단추 열기), SkillContext.hit이 on_skill_hit: 창 안에 반격 기술이 맞으면 무력화 게이지 크게 + 휘청.

const DATA := preload("res://data/combat/boss_counter.tres")
static var probe_cues := 0  # probe 전용
static var probe_hits := 0
static var probe_shakes := 0
## 금빛 창이 끝나는 판 시각 (EnemyAttack.now_sec).
const UNTIL := &"boss_counter_until"
## 마지막으로 본 예고 번호 (같은 예고에 두 번 열지 않게).
const SERIAL := &"boss_counter_serial"
## 창 안에 반격을 낸 뒤 그 반격이 닿기를 기다리는 판 시각 (반격은 순간이동·휘두름이라 창이 닫힌 뒤에 닿을 수 있다).
const ARMED := &"boss_counter_armed"
## 반격을 낸 뒤 이만큼(초) 안에 닿은 기술이 '받아침'.
const ARM_TIME := 1.0
## 성공한 반격 수 (시험·시뮬 기록), 열린 창 수.
const HITS := &"boss_counters"
const CUES := &"boss_counter_cues"
## 마지막으로 창을 연 판 시각 (min_interval).
const OPENED := &"boss_counter_opened"


static func open_now(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 매 틱 (BossStaging): 금빛 창 열기.
static func tick(e: Enemy, sp: EnemySpawner, d: BossCounterData = DATA) -> void:
	var a := e.attack if e else null
	if a == null or a.data == null or a.state != EnemyAttack.State.WINDUP or not a.data.counter_cue:
		return
	if int(e.get_meta(SERIAL, -1)) == a.windup_serial:
		return
	e.set_meta(SERIAL, a.windup_serial)
	var now := EnemyAttack.now_sec()
	if now - float(e.get_meta(OPENED, -INF)) < d.min_interval:
		return
	e.set_meta(OPENED, now)
	e.set_meta(UNTIL, now + d.window)
	e.set_meta(CUES, int(e.get_meta(CUES, 0)) + 1)
	probe_cues += 1
	print("[vs-counter] cue %s n %d" % [e.data.id, int(e.get_meta(CUES, 0))])  # probe 전용
	var fb := Feedback.instance
	if fb and fb.fx:
		fb.fx.add_ring(e.global_position, d.ring_radius, d.window, d.color)
	var p := MetaRef.valid(sp.target if sp else null) as Node
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.open_counter(d.window)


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
	probe_hits += 1
	print("[vs-counter] hit %s n %d" % [en.data.id, int(en.get_meta(HITS, 0))])  # probe 전용
	if BossBreak.applies(en):
		BossBreak.probe_tag = "counter"
		BossBreak.chip(en, d.chip_frac * en.poise.gauge_max * BossBreak.hit_mult(en))
	if not BossBreak.broken(en):
		BossReel.reel(en, d.reel)
	var fb := Feedback.instance
	if fb and fb.fx:
		fb.fx.add_label(en.global_position + Vector2(0, -en.body_radius * en.size_mult * 2.2), "받아쳤다!", d.color)


## 몸 금빛 번쩍 배율 (EnemySprite.flash_color, 창 동안만). 아니면 흰색(그대로).
static func glow(e: Enemy, d: BossCounterData = DATA) -> Color:
	return d.body_glow if open_now(e) else Color.WHITE
