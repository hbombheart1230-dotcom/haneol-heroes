class_name BossBreak
extends RefCounted
## 우두머리 무력화 게이지 (BossBreakData). 상태는 우두머리의 EnemyPoise (gauge = 깎인 양, gauge_max = 크기)와 메타 둘.
##   면역: 무력화가 아닐 때 우두머리는 기절·붙잡기·느려짐이 걸리지 않고, 그 몫이 게이지를 깎는다 (EnemyStatus가 부름).
##   피해: 받은 피해가 게이지를 깎는다 (4타·기술은 heavy_mult배, EnemyDamage가 부름).
##   무력화: 게이지가 다 깎이면 break_time초 쓰러짐 — 공격 취소, 받는 피해 × break_damage_mult, 그동안은 기절·느려짐이 그대로 먹는다.
##   회복: 마지막으로 깎인 뒤 regen_delay초 지나면 regen_per_sec씩 다시 찬다 (BossStaging이 tick).
##   틀이 걸린 우두머리 (BossFrame): 받는 피해 배율·무력화 길이는 틀 몫 — 필살 앞 체크(BossBreakCheck) 안이면 그로기, 밖이면 짧은 휘청
##   (피해 배율·잠금 없음), 체크 동안 깎기 × 영웅별 check_k.

const DATA := preload("res://data/combat/boss_break.tres")
## 무력화가 끝나는 판 시각 (EnemyAttack.now_sec).
const UNTIL := &"boss_break_until"
## 마지막으로 깎인 판 시각.
const LAST := &"boss_break_last"
## 무력화 수 (시험·시뮬 기록).
const COUNT := &"boss_breaks"
## 무력화가 끝난 뒤 깎이지 않는 때가 끝나는 판 시각 (lock_after).
const LOCK_UNTIL := &"boss_break_lock"
## 시뮬 탐침 (도구만 건다, 게임은 비어 있음): 게이지에 실제로 더한 몫마다 probe.call(e, 출처, 더한 게이지 비율, 셈 배율 전 비율).
## 출처: stun·slow (묶임 몫) / basic·heavy·skill·full·counter (피해, BossSkillBreak 종류) / parry (BossCounter) / shake / flag (군기).
static var probe: Callable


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
	var f := BossFrame.of(e)
	if f and applies(e, d):
		return BossFrame.hp_mult(e, f)
	return d.break_damage_mult if applies(e, d) and broken(e) else 1.0


## 남은 게이지 비율 1 → 0 (무력화 중이면 0). 막대 그림용. 규칙이 없으면 -1.
static func ratio(e: Enemy, d: BossBreakData = DATA) -> float:
	if not applies(e, d):
		return -1.0
	if broken(e):
		return 0.0
	return clampf(1.0 - e.poise.gauge / e.poise.gauge_max, 0.0, 1.0)


## 기절·붙잡기 seconds초가 막혔다: 게이지를 깎는다.
static func on_stun(e: Enemy, seconds: float, d: BossBreakData = DATA) -> void:
	chip(e, BossCcCover.fresh(e, BossCcCover.STUN_UNTIL, seconds) * d.stun_per_sec * e.poise.gauge_max * cc_mult(e), d, true, &"stun")


## 느려짐(factor, seconds)이 막혔다.
static func on_slow(e: Enemy, factor: float, seconds: float, d: BossBreakData = DATA) -> void:
	chip(e, BossCcCover.fresh(e, BossCcCover.SLOW_UNTIL, seconds) * clampf(1.0 - factor, 0.0, 1.0) * d.slow_per_sec * e.poise.gauge_max * cc_mult(e), d, true, &"slow")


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
	var f := BossFrame.of(e)
	if f:
		BossFrame.on_damage(e, f)  # 그로기 상한
	if applied <= 0 or broken(e):
		return
	var hm := d.heavy_mult if heavy else 1.0
	if f == null:
		chip(e, float(applied) * d.damage_k * hm * hit_mult(e), d, false, &"heavy" if heavy else &"basic")  # 게이지 크기 = 최대 체력 × boss_stagger_frac 이라 피해와 같은 단위
		return
	applied = roundi(applied / maxf(BossFrame.hp_mult(e, f), 0.01))  # 게이지는 갑옷·막는 상태 전 피해로
	var sb := BossSkillBreak.data_of(e)
	var kind := BossSkillBreak.pending(e)
	var amount := float(applied) * d.damage_k * BossSkillBreak.factor(sb, kind, hm) * hit_mult(e)  # 기술 무력화: 기술은 heavy_mult 대신 종류별 배율
	var before := ratio(e, d)
	chip(e, amount, d, false, _src(kind, heavy))
	BossSkillBreak.note(e, kind, before, sb)  # 시뮬 기록 (실제 깎인 몫) + 깎인 자리 그림


## 탐침 출처 이름 (피해 몫): 기술 종류, 없으면 4타·큰 맞음(heavy)과 평타.
static func _src(kind: BossSkillBreak.Kind, heavy: bool) -> StringName:
	match kind:
		BossSkillBreak.Kind.SKILL:
			return &"skill"
		BossSkillBreak.Kind.FULL:
			return &"full"
		BossSkillBreak.Kind.COUNTER:
			return &"counter"
	return &"heavy" if heavy else &"basic"


## 게이지를 amount만큼 깎는다. 다 깎이면 무력화. cc = 묶임 몫 (셈 동안 막대면 check_cc_k, 아니면 check_k).
static func chip(e: Enemy, amount: float, d: BossBreakData = DATA, cc: bool = false, src: StringName = &"") -> void:
	var chk := BossBreakCheck.checking(e)
	var raw := amount
	if chk:
		var cf := BossFrame.of(e)
		if not BossCheckWindows.drains(e, cf):  # 창 모드: 셈 동안 흰 창 밖 맞음은 안 깎음
			return
		amount *= BossFrame.check_k(e, cf, cc) * BossCheckWindows.k_mult(cf)  # 필살 앞 체크: 영웅별 깎기 배율, 잠금은 보지 않음
	if not applies(e, d) or broken(e) or amount <= 0.0 or (chk and BossFrame.resting(e)) or (not chk and EnemyAttack.now_sec() < float(e.get_meta(LOCK_UNTIL, -INF))) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0 \
			or e.poise.immune_left > 0.0:  # 격노 단계 휘청 면역 (BossPhaseData.stagger_immune)
		return
	e.set_meta(LAST, EnemyAttack.now_sec())
	var feel := e.data.boss_feel
	if feel and feel.break_gauge_mult > 0.0:
		amount /= feel.break_gauge_mult  # 우두머리별 게이지 크기 (모든 몫을 나눔)
	if chk:
		amount = BossCheckWindows.take(e, BossFrame.of(e), amount)  # 창 하나가 깎는 몫 상한 (두 창이 있어야 깸)
	if probe.is_valid():
		probe.call(e, src, minf(amount, e.poise.gauge_max - e.poise.gauge) / e.poise.gauge_max, raw / e.poise.gauge_max)
	e.poise.gauge += amount
	if e.poise.gauge >= e.poise.gauge_max:
		open(e, d)


## 게이지 몫 frac(게이지 크기 비율)을 곧바로 깎는다 (군기를 꺾음, BossFlag): 체크·영웅·우두머리 배율 없이. 다 깎이면 무력화.
static func cut_share(e: Enemy, frac: float, d: BossBreakData = DATA) -> void:
	if not applies(e, d) or broken(e) or frac <= 0.0 or (BossBreakCheck.checking(e) and BossFrame.resting(e)) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0:
		return
	var before := ratio(e, d)
	e.set_meta(LAST, EnemyAttack.now_sec())
	if probe.is_valid():
		probe.call(e, &"flag", minf(frac, 1.0 - e.poise.gauge / e.poise.gauge_max), frac)
	e.poise.gauge += frac * e.poise.gauge_max
	if e.poise.gauge >= e.poise.gauge_max:
		open(e, d)
	else:
		e.set_meta(BossSkillBreak.CUT, [EnemyAttack.now_sec(), before])  # 깎인 자리 그림 (기술과 같은 획)


## 무력화를 연다.
static func open(e: Enemy, d: BossBreakData = DATA) -> void:
	if SwingThrough.defers(e) and not BossPilsalDodge.opening(e) and not BossBreakCheck.checking(e):  # 예고 중에 깨짐: 친 뒤에 연다 (끝까지 휘두름, 필살 앞 체크는 그대로 끊음)
		SwingThrough.later(e, &"break", func() -> void:
			if not broken(e):  # 그새 다른 길로 깨졌으면 다시 열지 않음 (횟수·그로기 부르기가 겹치지 않게)
				open(e, d))
		return
	var f := BossFrame.of(e)
	var secs := BossFrame.open_break(e, f) if f else d.break_time  # 틀: 체크 안이면 그로기, 밖이면 휘청
	e.poise.gauge = 0.0
	e.poise.gauge_max *= d.growth
	e.set_meta(UNTIL, EnemyAttack.now_sec() + secs)
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	e._stun_left = maxf(e._stun_left, secs)
	if e.attack:
		e.attack.cancel()
	e._stop_charge()
	if e.reaction and e.sprite:
		e.reaction.anim_left = e.reaction.data.hit_anim_time
		EnemySprite.start_hit(e)
	EnemySprite.show_pose(e, &"down", secs)  # 시트에 쓰러짐이 있을 때만
	if f and e.has_meta(BossFrame.GROGGY):
		BossFrameCalls.on_groggy(e)  # 그로기: 외침 + 무리가 몰려와 막음
	var fb := Feedback.instance
	if fb and fb.feel.impact_data().stagger_gugak != &"":
		fb.play(fb.feel.impact_data().stagger_gugak, 0.0)
	Feedback.poise_broken(e.global_position, true)
	if f:
		BossBreakCheck.on_break(e)  # 체크 안이면 필살 취소
	EnemyDamage.update_mult(e)


## 매 물리 틱 (BossStaging): 다시 차기, 무력화가 끝나면 피해 배율 되돌리기.
static func tick(e: Enemy, delta: float, d: BossBreakData = DATA) -> void:
	if not applies(e, d):
		return
	var f := BossFrame.of(e)
	if f:
		SwingThrough.tick(e)
		BossBreakCheck.tick(e)
	var now := EnemyAttack.now_sec()
	if e.has_meta(UNTIL) and now >= float(e.get_meta(UNTIL)):
		e.remove_meta(UNTIL)
		if f:
			BossFrame.end_break(e)  # 틀: 잠금 없음
		elif d.lock_after > 0.0:
			e.set_meta(LOCK_UNTIL, now + d.lock_after)
		EnemyDamage.update_mult(e)
	if f:
		BossFrame.tick(e, f)  # 군기가 쓰러짐·체크 끝 등으로 배율이 바뀌면
	if broken(e) or now - float(e.get_meta(LAST, -INF)) < d.regen_delay:
		return
	e.poise.gauge = maxf(e.poise.gauge - d.regen_per_sec * e.poise.gauge_max * delta, 0.0)
