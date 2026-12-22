class_name BossCounter
extends RefCounted
## 우두머리 카운터 신호 (BossCounterData). BossStaging이 매 틱 tick: counter_cue 공격의 예고가 시작되면 금빛 창을 열고
## (고리·몸 번쩍·영웅 반격 단추 열기), SkillContext.hit이 on_skill_hit: 창 안에 반격 기술이 맞으면 무력화 게이지 크게 + 휘청.

const DATA := preload("res://data/combat/boss_counter.tres")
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
## 마지막으로 받아치기 휘청을 건 판 시각 (min_interval: 이 뒤 그만큼은 받아쳐도 휘청 없이 게이지만 깎는다).
const LAST_REEL := &"boss_counter_last_reel"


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
	e.set_meta(UNTIL, EnemyAttack.now_sec() + d.window)
	e.set_meta(CUES, int(e.get_meta(CUES, 0)) + 1)
	var fb := Feedback.instance
	if fb and fb.fx:
		if not d.weapon_cue.has(String(e.data.id) if e.data else ""):  # 무기 끝 빛살을 쓰는 적은 고리 없음 (cue_flash가 그림)
			fb.fx.add_ring(e.global_position, d.ring_radius, d.window, d.color)
		cue_flash(e, fb.fx, sp.target if sp else null, d)
	var p := MetaRef.valid(sp.target if sp else null) as Node
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.open_counter(d.window)


## '지금 받아쳐라' 흰 먹 번쩍 (창 여는 순간 한 번): 몸에 붙은 흰 붓 고리 + 영웅 쪽 칼 높이 흰 획. 시뮬에선 안 함.
static func cue_flash(e: Enemy, fx: FxLayer, target: Node2D, d: BossCounterData) -> void:
	if d.cue_time <= 0.0 or GameTime.clock.is_valid():
		return
	var br := e.body_radius * EnemySprite.look(e)  # 그림 크기를 따라 (크기 기준표 12-13)
	if not WeaponCueFx.play(e, fx, d):
		fx.add_ring(e.global_position, br * d.cue_ring_k, d.cue_time, d.cue_color)
	var to := (target.global_position - e.global_position) if target and is_instance_valid(target) else Vector2.RIGHT
	var chest := e.global_position + Vector2(0, (e.data.sprite_offset.y if e.data else -24.0) * EnemySprite.look(e) * 0.6)
	fx.add_slash(chest, chest + to.normalized() * br * d.cue_glint_len, d.cue_glint_width, d.cue_time, d.cue_color)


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


## 몸 금빛 번쩍 배율 (EnemySprite.flash_color, 창 동안만). 아니면 흰색(그대로).
static func glow(e: Enemy, d: BossCounterData = DATA) -> Color:
	return d.body_glow if open_now(e) else Color.WHITE
