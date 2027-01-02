class_name EnemyDamage
extends RefCounted
## 적이 맞았을 때 (Enemy._on_damaged)와 받는 피해 배율 (Enemy._update_damage_mult). 모든 적 공통:
## 번쩍임·맞은 방향, 개별 멈춤·맞는 반응·돌진 멈춤·예고 끊김, 보스 단계·대형 부르기, 무게 게이지, 피해 글자.
## 종류별 갈래(잡몹 경직·정예 갑옷·보스 단계)는 HitReaction·EnemyPoise·BossPhases가 데이터로 가른다.
## enemy.gd에서 나눔 (400줄, 동작 같음).

## 이번 타가 미는 방향 (Vector2 meta): 때리는 쪽이 피해 직전에 붙이고 바로 뗀다 (SetPieceSweep).
const BLOW := &"blow_dir"
## 이번 타는 영웅의 속성(순신의 물 등)으로 쓰러지지 않는다: 군대별 예전 모습 (배의 포격, SetPieceSweepData.fell_plain).
const PLAIN := &"fell_plain"


static func on_damaged(e: Enemy, applied: int) -> void:
	applied = FrenzyRoll.hold(e, applied)  # 광폭 전: 문턱 아래로 못 내려감, 되돌린 만큼 맞은 피해도 줆 (다른 체력 문턱보다 먼저, 12-22)
	var feel := Feedback.feel_data()
	if BossHitTier.body_flash(e, applied, e.heavy_pending or e.hit_power == HitReaction.Power.BIG):  # 틀 대장: 몸 전체 번쩍은 큰 타에만, 나머지는 맞은 데만 (12-23)
		BossFlash.hit(e, feel.flash_time)  # 대장급은 짧게·실제 시간·끝난 뒤 쉼 (BossFlashData)
	e._last_damage = applied
	if e.has_meta(BLOW):  # 영웅이 아닌 것에 맞음 (아군 장면의 쓸기): 민 쪽으로
		e._last_hit_dir = e.get_meta(BLOW)
	elif e.target and is_instance_valid(e.target):
		var d := e.global_position - e.target.global_position
		e._last_hit_dir = d.normalized() if d.length_squared() > 0.01 else e._last_hit_dir
	var away := HitBlow.away_of(e.global_position, e._last_hit_dir) if HitBlow.mine(e) else e._last_hit_dir  # 불려 온 영웅이 쳤으면 그 자리에서
	if applied > 0 and not e.health.is_dead():
		if not e.soft_hit:
			e.freeze(feel.freeze_for(applied) * BossHitTier.shake_mult(e, applied))  # 대장: 단계마다 멈칫(떨림) 길이 (맞은 대장만)
			EnemyHitLean.on_hit(e, applied, away)  # 적장: 칼 가는 쪽으로 몸이 넘어간다 (그림만, 12-23)
			MountSteady.on_hit(e)  # 말: 큰 타를 네 발로 버티며 흙 (그림만, 35)
			BossHitTier.flinch(e, applied)  # 대장: 단계마다 움찔 크기 (갑옷 작게, 휘청·기꺾 크게) — on_hit 앞에서 이 타의 배율만
			if e.reaction and e.reaction.on_hit(applied, e.health.max, e._last_hit_dir, e.hit_crowd, e.hit_power) and e.sprite:
				EnemySprite.start_hit(e)  # 멈춤 동안 첫 프레임, 멈춤 뒤 나머지 (R1)
			if e.reaction and e.reaction.is_staggered():
				e._stop_charge()  # 잡몹 돌진은 맞으면 멈춘다 (정예·보스는 그대로 밀고 온다)
			EnemyHits.on_hit(e, e.heavy_pending)  # 잡몹 예고 끊김 · 강타 멈춤·넘어짐
			HitCounter.on_hit(e)  # 받아치기 자세 중 맞음 → 반격 (EnemyAttackData.on_hit_counter, 기본 끔)
			if Brace.elite(e):
				Brace.on_hit(e)  # 정예: 오래 이어 맞으면 털고 밀쳐내기 (CommanderThreatData.brace)
		FarAnswers.on_damaged(e)  # 먼 데서 맞음에 답 (성질 있을 때만, 세종 전장 12-16)
		BossPhases.on_damaged(e)  # 보스 단계 (66%·33%)
		BossCalls.on_damaged(e)  # 체력 40·25·10%에서 그 전장 대형을 부른다
		BossFrameCalls.on_damaged(e)  # 보스 틀: 체력 70%에 중간 우두머리 + 무리 (물러섰다 다시 뛰어듦)
		GiantPart.on_damage(e, applied)  # 고정 거대형 부위 파괴 (팔이 나와 있을 때)
		StopShake.on_hit(e)  # 큰 순간 시험판: 대장·정예 큰 타 → 멈춤 동안 몸 떨림 (그림만)
		if BossBreak.applies(e):  # 우두머리: 피해가 무력화 게이지를 깎는다 (4타·기술은 더)
			BossBreak.on_damage(e, applied, e.heavy_pending or e.hit_power == HitReaction.Power.BIG)
			BossFrame.on_hit(e)  # 보스 틀 막는 상태면 '막힘'
		elif e.poise:
			EnemyHits.on_poise(e, e.poise.on_damage(applied))
	if GuardIcon.shows(e) and not e.health.is_dead() and GuardIcon.guarding(e):
		GuardIcon.pulse(e)  # 머리 위 방패가 뛴다 (막힌 타, 12-17)
	HeroRally.on_enemy_damaged(e, applied)  # 되찾기: 이 적이 노리던 영웅이 맞은 몫을 쥐고 있으면 돌려준다
	var at := GuardIcon.number_begin(e)  # 막는 동안엔 방패 옆 한 숫자에 쌓음 (몸 위에 쌓이지 않게)
	var style := EnemyHits.number_style(applied, e.heavy_pending)
	if applied > 0 and DamageMark.shows_number(e):
		style = FxLayer.NUMBER_EXPOSED  # 더 아프게 맞는 중: 금빛 큰 숫자 (12-23)
	var bonus := GuardIcon.label_bonus(e, e._bonus) if applied > 0 else HitBonus.NONE  # 방패가 있으면 '막힘' 글자 없이
	var tier := BossHitTier.for_hit(e, applied)
	if tier == BossHitTier.Tier.NONE:
		Feedback.enemy_hit(e.global_position, applied, e._last_hit_dir, style, bonus, at, e)
	else:  # 대장: 무적 튕김 / 갑옷 덜 박힘 / 휘청 박힘 / 기꺾 가장 깊게 (12-23)
		BossHitTier.hit(e, tier, applied, e._last_hit_dir, style, bonus, at, e.heavy_pending or e.hit_power == HitReaction.Power.BIG)
	GuardIcon.number_end(e, at)
	update_mult(e)
	e.queue_redraw()


## 정면을 막는 적까지 모두 셈하는 배율 (맞았을 때 띄울 글자 깃발 _bonus도 정한다).
static func full_mult(e: Enemy) -> float:
	var to_p := EnemySteer.dir_to_target(e)
	var facing := ShieldBlock.facing(e, e.attack.aim_dir if e.attack and e.attack.is_busy() else to_p)  # 세운 방패는 고정 앞면
	e._bonus = EnemyHits.bonus_flags(e)
	return e.brain.damage_mult(e.attack, facing, to_p, e.affix.damage_taken_mult if e.affix else 1.0) \
		* HitBonus.mult(e._bonus, EnemyHits.impact()) * HeroGrowth.run_damage_mult * (0.0 if e.phase_invuln > 0.0 else 1.0) * FixedGiant.mult(e) * BossBreak.mult(e) * GiantOpening.mult(e)  # 영웅 성장 피해 배율 · 고정 거대형 뱃전


## 정면을 막지 않는 적 (front_guard_deg 0): full_mult와 같은 값을, 늘 1인 곱은 묻지 않고 (적마다 걸음마다 불려 S20 무리에서 가장 비싼 셈, 40).
static func plain_mult(e: Enemy) -> float:
	var a := e.attack
	var to_p := EnemySteer.dir_to_target(e)
	var body := to_p  # EnemyHits.body_facing과 같은 차례
	if a and a.is_busy():
		body = a.aim_dir
	elif e.velocity.length_squared() > 100.0:
		body = e.velocity.normalized()
	var feel := EnemyHits.impact()
	e._bonus = HitBonus.flags(a != null and a.state == EnemyAttack.State.WINDUP, body, to_p, feel.back_arc_deg)
	var m := e.affix.damage_taken_mult if e.affix else 1.0
	if a and a.state == EnemyAttack.State.RECOVER:
		m *= e.brain.ai.punish_mult
	m *= HitBonus.mult(e._bonus, feel)  # 곱하는 차례도 full_mult 그대로: 묶어 곱하면 끝자리가 달라 반올림이 1 갈린다
	m *= HeroGrowth.run_damage_mult
	if e.phase_invuln > 0.0:
		m *= 0.0
	if e.has_meta(FixedGiant.META):
		m *= FixedGiant.mult(e)
	if e.data and e.data.is_boss:
		m *= BossBreak.mult(e)
	return m * GiantOpening.mult(e) if e.has_meta(GiantOpening.LEFT) else m


## 받는 피해 배율 (경직 처벌 × 정면 방패 × 변종 × 반격·뒤치기)을 체력 애드온의 modifier로. 바뀔 때만 새로 만든다.
static func update_mult(e: Enemy) -> void:
	if e.brain == null:
		return
	var beh := e.brain.beh
	var m := full_mult(e) if beh and beh.front_guard_deg > 0.0 else plain_mult(e)  # 정면을 막는 적만 앞면을 셈한다 (대부분의 졸병은 아래 짧은 길, 같은 값)
	if is_equal_approx(m, e._damage_mult):
		return
	e._damage_mult = m
	var mod := HealthModifier.new(_owed_hit(e), m)
	e.health.modifiers[HealthActionType.Enum.NONE] = mod
	e.health.modifiers[HealthActionType.Enum.KINETIC] = mod


## 체력은 정수로만 깎인다: 갑옷(×0.25)에 맞은 작은 타가 0이 되며 사라지지 않게, 깎인 소수를 다음 타에 얹는다 (39).
## 올림으로 더 준 타는 그대로 둔다 (순신 평타 10 → 3): 갚게 하면 0장부터 대장에게 약해진다. exact = 배율대로의 피해.
static func carry(e: Enemy, exact: float, applied: int) -> void:
	if e.health.is_dead():
		e._damage_owed = 0.0
		var last := e.health.modifiers.get(HealthActionType.Enum.NONE) as HealthModifier
		if last:
			last.incrementer = 0
		return
	var due := maxf(exact, roundi(exact))
	if e._damage_owed == 0.0 and due == applied:  # 갑옷이 없는 졸병은 늘 여기서 끝난다
		return
	e._damage_owed += due - applied
	var mod := e.health.modifiers.get(HealthActionType.Enum.NONE) as HealthModifier
	if mod:
		mod.incrementer = _owed_hit(e)  # KINETIC도 같은 것을 나눠 쓴다 (update_mult)


## 빚을 다음 타의 배율 앞 피해로 (모자라게 잘라 1보다 작은 빚에는 흔들리지 않게). 무적(×0)인 동안에는 쥐고만 있는다.
static func _owed_hit(e: Enemy) -> int:
	return 0 if e._damage_mult <= 0.0 else maxi(int(e._damage_owed / e._damage_mult), 0)  # 더 준 것을 도로 빼앗지 않는다: 어느 타도 예전보다 덜 주지 않는다
