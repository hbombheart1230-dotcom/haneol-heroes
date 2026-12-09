class_name BossBreak
extends RefCounted
## 우두머리 무력화 게이지 (BossBreakData). 상태는 우두머리의 EnemyPoise (gauge = 깎인 양, gauge_max = 크기)와 메타 둘.
##   면역: 무력화가 아닐 때 우두머리는 기절·붙잡기·느려짐이 걸리지 않고, 그 몫이 게이지를 깎는다 (EnemyStatus가 부름).
##   피해: 받은 피해가 게이지를 깎는다 (4타·기술은 heavy_mult배, EnemyDamage가 부름).
##   무력화: 게이지가 다 깎이면 break_time초 쓰러짐 — 공격 취소, 받는 피해 × break_damage_mult, 그동안은 기절·느려짐이 그대로 먹는다.
##   회복: 마지막으로 깎인 뒤 regen_delay초 지나면 regen_per_sec씩 다시 찬다 (BossStaging이 tick).

const DATA := preload("res://data/combat/boss_break.tres")
static var probe_breaks := 0  # probe 전용: 판마다 센 무력화
static var probe_boss_t := 0.0  # probe 전용
static var probe_stun_t := 0.0  # probe 전용
static var probe_tag := "other"  # probe 전용: 다음 chip의 출처
static var probe_src := {}  # probe 전용: 출처별 깎은 게이지 (게이지 크기 배)
static var probe_hp_broken := 0.0  # probe 전용: 무력화 동안 깎인 체력
static var probe_hp_all := 0.0  # probe 전용: 우두머리가 잃은 체력 전부
## 무력화가 끝나는 판 시각 (EnemyAttack.now_sec).
const UNTIL := &"boss_break_until"
## 마지막으로 깎인 판 시각.
const LAST := &"boss_break_last"
## 무력화 수 (시험·시뮬 기록).
const COUNT := &"boss_breaks"
## 무력화가 끝난 뒤 깎이지 않는 때가 끝나는 판 시각 (lock_after).
const LOCK_UNTIL := &"boss_break_lock"
## 무력화가 열릴 때 체력 (break_hp_cap).
const HP0 := &"boss_break_hp0"


## 이 적에게 무력화 규칙이 걸리나 (우두머리, 게이지가 있음).
static func applies(e: Enemy, d: BossBreakData = DATA) -> bool:
	return d != null and d.enabled and e != null and is_instance_valid(e) and e.data != null and e.data.is_boss \
		and e.poise != null and e.poise.gauge_max > 0.0


static func broken(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 묶임·느려짐이 막히나 (무력화 아닐 때의 우두머리).
static func immune(e: Enemy, d: BossBreakData = DATA) -> bool:
	return applies(e, d) and not broken(e)


## 받는 피해 배율 (무력화 동안만).
static func mult(e: Enemy, d: BossBreakData = DATA) -> float:
	if not applies(e, d):
		return 1.0
	return d.break_damage_mult if broken(e) else armor(e, d)


## 무력화가 아닐 때 받는 체력 피해 배율 (갑옷, 레이드 1안 시험 12-09). 고정 거대형(구루시마)은 뱃전이 이미 갑옷이라 1.
static func armor(e: Enemy, d: BossBreakData = DATA) -> float:
	var feel := e.data.boss_feel if e and e.data else null
	if feel and feel.fixed_giant:
		return 1.0
	return d.check_armor if BossBreakCheck.checking(e) else d.armor_mult


## 남은 게이지 비율 1 → 0 (무력화 중이면 0). 막대 그림용. 규칙이 없으면 -1.
static func ratio(e: Enemy, d: BossBreakData = DATA) -> float:
	if not applies(e, d):
		return -1.0
	if broken(e):
		return 0.0
	return clampf(1.0 - e.poise.gauge / e.poise.gauge_max, 0.0, 1.0)


## 기절·붙잡기 seconds초가 막혔다: 게이지를 깎는다.
static func on_stun(e: Enemy, seconds: float, d: BossBreakData = DATA) -> void:
	probe_tag = "cc"
	chip(e, seconds * d.stun_per_sec * e.poise.gauge_max * cc_mult(e), d)


## 느려짐(factor, seconds)이 막혔다.
static func on_slow(e: Enemy, factor: float, seconds: float, d: BossBreakData = DATA) -> void:
	probe_tag = "cc"
	chip(e, seconds * clampf(1.0 - factor, 0.0, 1.0) * d.slow_per_sec * e.poise.gauge_max * cc_mult(e), d)


## 이 우두머리를 상대하는 영웅의 피해·받아치기 몫 배율 (HeroData.break_hit_mult, 없으면 1).
static func hit_mult(e: Enemy) -> float:
	var p := MetaRef.valid(e.target) as Player if e else null
	return p.hero.break_hit_mult if p and p.hero else 1.0


## 이 우두머리를 상대하는 영웅의 묶음 몫 배율 (HeroData.break_cc_mult, 없으면 1).
static func cc_mult(e: Enemy) -> float:
	var p := MetaRef.valid(e.target) as Player if e else null
	return p.hero.break_cc_mult if p and p.hero else 1.0


## 받은 피해 applied (heavy = 4타·기술).
static func on_damage(e: Enemy, applied: int, heavy: bool, d: BossBreakData = DATA) -> void:
	if applied > 0:
		probe_hp_all += applied
		if broken(e):
			probe_hp_broken += applied
	if broken(e) and d.break_hp_cap > 0.0 and float(e.get_meta(HP0, e.health.current)) - e.health.current >= d.break_hp_cap * e.health.max:
		e.set_meta(UNTIL, EnemyAttack.now_sec())  # 상한까지 깎였다: 갑옷이 돌아온다 (tick이 끝을 처리)
		e._stun_left = minf(e._stun_left, 0.05)
	if applied <= 0 or broken(e):
		return
	applied = roundi(applied / maxf(armor(e, d), 0.01))  # 게이지는 갑옷 전 피해로 (갑옷이 게이지까지 줄이지 않게)
	probe_tag = "heavy" if heavy else "dmg"
	chip(e, float(applied) * d.damage_k * (d.heavy_mult if heavy else 1.0) * hit_mult(e), d)  # 게이지 크기 = 최대 체력 × boss_stagger_frac 이라 피해와 같은 단위


## 게이지를 amount만큼 깎는다. 다 깎이면 무력화.
static func chip(e: Enemy, amount: float, d: BossBreakData = DATA) -> void:
	var tag := probe_tag
	probe_tag = "other"
	var chk := BossBreakCheck.checking(e)
	if chk:
		amount *= d.check_chip_k
	if not applies(e, d) or broken(e) or amount <= 0.0 or (not chk and EnemyAttack.now_sec() < float(e.get_meta(LOCK_UNTIL, -INF))) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0 \
			or e.poise.immune_left > 0.0:  # 격노 단계 휘청 면역 (BossPhaseData.stagger_immune)
		return
	probe_src[tag] = float(probe_src.get(tag, 0.0)) + amount / e.poise.gauge_max
	e.set_meta(LAST, EnemyAttack.now_sec())
	var feel := e.data.boss_feel
	if feel and feel.break_gauge_mult > 0.0:
		amount /= feel.break_gauge_mult  # 우두머리별 게이지 크기 (모든 몫을 나눔)
	e.poise.gauge += amount
	if e.poise.gauge >= e.poise.gauge_max:
		open(e, d)


## 무력화를 연다.
static func open(e: Enemy, d: BossBreakData = DATA) -> void:
	e.poise.gauge = 0.0
	e.poise.gauge_max *= d.growth
	e.set_meta(UNTIL, EnemyAttack.now_sec() + d.break_time)
	e.set_meta(HP0, e.health.current)
	e.set_meta(&"boss_break_t0", EnemyAttack.now_sec())  # probe 전용
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	probe_breaks += 1
	print("[vs-break] %s n %d" % [e.data.id, int(e.get_meta(COUNT, 0))])  # probe 전용
	e._stun_left = maxf(e._stun_left, d.break_time)
	if e.attack:
		e.attack.cancel()
	e._stop_charge()
	if e.reaction and e.sprite:
		e.reaction.anim_left = e.reaction.data.hit_anim_time
		EnemySprite.start_hit(e)
	EnemySprite.show_pose(e, &"down", d.break_time)  # 시트에 쓰러짐이 있을 때만
	var fb := Feedback.instance
	if fb and fb.feel.impact_data().stagger_gugak != &"":
		fb.play(fb.feel.impact_data().stagger_gugak, 0.0)
	Feedback.poise_broken(e.global_position, true)
	BossArmorFx.on_break(e, d.break_time)
	BossBreakCheck.on_break(e)
	EnemyDamage.update_mult(e)


## 매 물리 틱 (BossStaging): 다시 차기, 무력화가 끝나면 피해 배율 되돌리기.
static func tick(e: Enemy, delta: float, d: BossBreakData = DATA) -> void:
	if not applies(e, d):
		return
	BossBreakCheck.tick(e)
	var now := EnemyAttack.now_sec()
	if e.has_meta(UNTIL) and now >= float(e.get_meta(UNTIL)):
		e.remove_meta(UNTIL)
		print("[vs-brk-hp] %s %.4f secs %.2f" % [e.data.id, (float(e.get_meta(HP0, e.health.current)) - e.health.current) / maxf(e.health.max, 1.0),
			now - float(e.get_meta(&"boss_break_t0", now))])  # probe 전용: 이 무력화에 깎인 체력 (최대 체력 비율)·실제 길이
		if d.lock_after > 0.0:
			e.set_meta(LOCK_UNTIL, now + d.lock_after)
		EnemyDamage.update_mult(e)
	if broken(e) or now - float(e.get_meta(LAST, -INF)) < d.regen_delay:
		return
	e.poise.gauge = maxf(e.poise.gauge - d.regen_per_sec * e.poise.gauge_max * delta, 0.0)
