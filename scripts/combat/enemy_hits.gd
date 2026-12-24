class_name EnemyHits
extends RefCounted
## 적이 맞았을 때의 던파식 처리 (enemy.gd가 400줄을 넘지 않게 나눔, docs/research/dnf_benchmark.md):
## 반격·뒤치기 판정, 슈퍼아머 없는 잡몹의 예고 끊김 (B1), 3타째 강타의 멈춤·넘어짐 (B4·B8).


static func impact() -> ImpactFeelData:
	return Feedback.feel_data().impact_data()


## 적이 보는 방향: 공격 중이면 겨눈 쪽, 걷는 중이면 걷는 쪽, 아니면 영웅 쪽.
static func body_facing(e: Enemy) -> Vector2:
	if e.attack and e.attack.is_busy():
		return e.attack.aim_dir
	if e.velocity.length_squared() > 100.0:
		return e.velocity.normalized()
	return EnemySteer.dir_to_target(e)


## 지금 맞으면 반격·뒤치기인지 (HitBonus 깃발). 적 → 영웅 방향으로 판정한다 (때리는 쪽은 늘 영웅).
static func bonus_flags(e: Enemy) -> int:
	var windup := e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
	var to := EnemySteer.dir_to_target(e)
	var f := HitBonus.flags(windup, body_facing(e), to, impact().back_arc_deg)
	if e.brain and e.brain.beh and (e.brain.beh.guard_opens_on_attack or e.brain.beh.hold_facing or ShieldGrunt.active(e)):  # 문지기·세운 방패: 막힌 타에 '막힘' (받는 배율과 같은 보는 방향)
		var facing := ShieldBlock.facing(e, e.attack.aim_dir if e.attack and e.attack.is_busy() else to)
		if e.brain.guarded(e.attack, facing, to):
			f = (f & ~HitBonus.BACK) | HitBonus.GUARD  # 막힌 타는 뒤치기가 아니다 (밀려 뒷걸음질한 걸음 방향으로 잘못 뜨지 않게)
	return f


## 슈퍼아머 (중장병) 또는 잡몹이 아님: 끊기지도 넘어지지도 않는다.
static func is_armored(e: Enemy) -> bool:
	return e.reaction == null or e.reaction.tier != HitReaction.Tier.TRASH or (e.data != null and e.data.super_armor)


## 피해를 받고 살아 있을 때 (Enemy._on_damaged). heavy = 영웅 3타째 강타.
static func on_hit(e: Enemy, heavy: bool) -> void:
	var d := impact()
	if not is_armored(e) and e.attack and e.attack.can_interrupt():
		e.attack.interrupt(d.interrupt_cooldown, d.interrupt_rearm, d.interrupt_guard_next)
		e.reaction.add_stagger(d.interrupt_stagger)
		e._stop_charge()
	if not is_armored(e) and e.data and e.data.hit_resets_attack and e.attack and e.reaction.is_staggered():
		e.attack.restart_wait(d.reset_max_gap_mult)
	if heavy:
		e.freeze(d.heavy_freeze)
		knock_down(e)
	var w := e.data.hit_weight if e.data else null
	if w and w.down_power >= 0 and e.hit_power >= w.down_power:  # 묵직한 적도 가장 큰 타에는 넘어진다 (HitWeightData.down_power)
		knock_down(e, true)
	ShieldBlock.on_hit(e, EnemyAttack.now_sec(), heavy)  # 세운 방패: 앞이면 세운 이가 되쏨, 뒤면 쓰러짐


## 회피 성공 휘청 (반격하는 순간 K1, 메인 결정 2026-12-01): 잡몹만 묶는다.
## 우두머리·정예·슈퍼아머(is_armored)는 자세·단계 면역 그대로 — 묶지 않고 그림만 움찔(HitReaction.jolt).
## 같은 적은 cooldown초 안에 다시 안 걸린다 (EnemyAttack.now_sec: 시뮬은 고정 틱 시간), 예고는 기존 끊기 규칙(쿨·다시 걸림),
## 경직은 HitReaction.add_stagger(이어진 경직 상한·쉼). 걸렸으면 true.
## through_armor: 정예도 묶음 (받아치기 사슬만 정예일 때 씀; 중간 우두머리·우두머리는 안 넘김).
static func parry_stagger(e: Enemy, seconds: float, cooldown: float = 0.0, from := Vector2.ZERO, through_armor: bool = false) -> bool:
	if e == null or not is_instance_valid(e) or e.health.is_dead() or seconds <= 0.0:
		return false
	var dir := e.global_position - from
	var armored := is_armored(e) and not (through_armor and e.reaction != null and e.data != null and not e.data.is_boss)
	if armored:
		if e.reaction:
			e.reaction.jolt(dir)
			EnemyHitLean.on_hit(e, 1, dir)
		return false
	var now := EnemyAttack.now_sec()
	if now < float(e.get_meta(&"parry_cd_until", -INF)):
		return false
	var d := impact()
	if e.attack and e.attack.can_interrupt():
		e.attack.interrupt(d.interrupt_cooldown, d.interrupt_rearm, d.interrupt_guard_next)
	if not e.reaction.add_stagger(seconds):
		return false
	e.set_meta(&"parry_cd_until", now + cooldown)
	e._stop_charge()
	return true


## 둘레 radius px 안 적에게 parry_stagger. 걸린 수.
static func parry_near(list: Array, pos: Vector2, radius: float, seconds: float, cooldown: float = 0.0) -> int:
	var n := 0
	for x in list:
		var e := x as Enemy
		if e and is_instance_valid(e) and e.global_position.distance_to(pos) <= radius and parry_stagger(e, seconds, cooldown, pos):
			n += 1
	return n


## 넘어뜨리기 (잡몹, 슈퍼아머 아님): 예고를 버리고 돌진을 멈춘다. 넘어졌으면 true.
static func knock_down(e: Enemy, through_armor: bool = false) -> bool:
	if (is_armored(e) and not (through_armor and e.reaction and e.reaction.tier == HitReaction.Tier.TRASH)) or (e.attack and e.attack.state == EnemyAttack.State.WINDUP and not e.attack.can_interrupt()):
		return false  # 지켜진 예고 (끊긴 다음 예고)는 넘어뜨려도 버리지 않는다
	if not e.reaction.knock_down(impact()):
		return false
	if e.attack:
		if e.attack.state == EnemyAttack.State.WINDUP:
			e.attack.guard_next = e.attack.guard_next or impact().interrupt_guard_next
		e.attack.cancel()
	e._stop_charge()
	return true


## 갑옷 깨짐(정예) · 휘청(보스): 기절 저항(stun_scale)과 무관하게 정해진 시간 멈추고 맞는 동작.
static func on_poise(e: Enemy, ev: EnemyPoise.Event) -> void:
	if ev == EnemyPoise.Event.NONE or BossFrenzyRoar.roaring(e) or FoePairs.steady(e):  # 광폭 외침 중엔 휘청도 없음 · 협공 중 (자료가 켰을 때)
		return
	var broke := ev == EnemyPoise.Event.ARMOR_BREAK
	var fb := Feedback.instance
	if not broke and fb and fb.feel.impact_data().stagger_gugak != &"":
		fb.play(fb.feel.impact_data().stagger_gugak, 0.0)  # 우두머리 휘청 = 장구
	e._stun_left = maxf(e._stun_left, Enemy.AI.armor_break_stun if broke else Enemy.AI.boss_stagger_time)
	if e.attack:
		e.attack.cancel()
	e._stop_charge()
	if e.reaction and e.sprite:
		e.reaction.anim_left = e.reaction.data.hit_anim_time
		EnemySprite.start_hit(e)
	if broke:  # 갑옷이 깨지면 넘어졌다 일어나는 동작 (시트에 "down"이 있을 때, 기절 시간 동안)
		EnemySprite.show_pose(e, &"down", Enemy.AI.armor_break_stun)
	Feedback.poise_broken(e.global_position, broke)


## 피해 숫자 모양: 2 = 강타, 1 = 큰 피해, 0 = 보통.
static func number_style(applied: int, heavy: bool) -> int:
	if heavy:
		return 2
	return 1 if applied >= Feedback.feel_data().big_hit_damage else 0
