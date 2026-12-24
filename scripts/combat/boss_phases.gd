class_name BossPhases
extends RefCounted
## 보스 단계 (EnemyData.phases, 하데스식 66%·33%): 체력이 단계 문턱 아래로 내려가면 공격 목록 바꾸기·주기 단축,
## 부하 부르기(먹 번짐 예고 뒤), 잠깐 무적, 북소리·낙인. 단계 계산은 순수 함수라 테스트에서 직접 부른다.


## 문턱을 넘었지만 공격이 끝나기를 기다리는 단계 (BossPhaseData, tick이 READY에서 넘긴다).
const PENDING := &"phase_pending"


## 지금 들어가야 할 단계 번호 (phases 순서, 없으면 current 그대로). current = 이미 들어간 단계 수.
static func due(phases: Array, current: int, hp_frac: float) -> int:
	var i := current
	while i < phases.size() and hp_frac <= (phases[i] as BossPhaseData).hp_frac:
		i += 1
	return i


## 쿨타임을 mult배 한 공격 목록 사본 (공유 리소스를 바꾸지 않게).
static func scaled_patterns(list: Array, mult: float) -> Array:
	var out: Array = []
	for p in list:
		var a := (p as EnemyAttackData).duplicate() as EnemyAttackData
		a.cooldown *= mult
		out.append(a)
	return out


## 맞은 뒤 (Enemy._on_damaged, 살아 있을 때): 문턱을 넘었으면 새 단계로 (한 번에 여러 단계면 마지막 단계 것).
## 단계 뒤 광폭(BossFrenzy) 문턱도 본다 (같은 타에 둘 다면 새 단계 공격에 광폭을 건다).
static func on_damaged(e: Enemy) -> void:
	if e.data == null:
		return
	var frac := float(e.health.current) / maxf(e.health.max, 1)
	var target := due(e.data.phases, e.phase_index, frac)
	if target != e.phase_index:
		e.phase_index = target
		var ph: BossPhaseData = e.data.phases[target - 1]
		if BossStaging.of(e) and e.attack and (e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or BossBigBeat.holds_back(e)):
			e.set_meta(PENDING, ph)  # 예고·회복·조합·필살(답 창부터 그로기까지) 중이면 끝까지 치게 두고 READY에서 넘긴다 (지옥 한산 막힘, 메인 결정 가)
		else:
			enter(e, ph)
	BossFrenzy.check(e, frac)


## 매 프레임 (BossStaging._physics_process, 광폭 tick보다 먼저): 미룬 단계 넘김을 공격이 끝나 READY가 되면 한다.
## 그 사이 문턱을 더 넘었으면 마지막 단계만 (예전처럼 한 번에 여러 단계면 마지막 것). 죽었으면 버린다.
## BossStaging이 없는 적(단계가 있는 정예 등)은 미루지 않는다 — on_damaged에서 바로 넘긴다.
static func tick(e: Enemy) -> void:
	if not is_instance_valid(e) or not e.has_meta(PENDING):
		return
	if e.health == null or e.health.is_dead():
		e.remove_meta(PENDING)
		return
	if e.attack and (e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or BossBigBeat.holds_back(e)):
		return
	var ph := e.get_meta(PENDING) as BossPhaseData
	e.remove_meta(PENDING)
	if ph:
		enter(e, ph)


static func enter(e: Enemy, ph: BossPhaseData) -> void:
	if e.attack:
		e.attack.cancel()
		if not ph.patterns.is_empty():
			var list := scaled_patterns(ph.patterns, ph.cooldown_mult)
			if BossFrenzy.on(e):  # 광폭은 단계가 아니라 상태: 새 단계 공격에도 그대로
				list = BossFrenzy.tuned_for(e, list)
				BossFrenzy.phase_swapped(e)
			e.attack.set_patterns(list)
			CommanderKit.apply(e)  # 정예·중간 우두머리 단계 공격도 두 속도로 (우두머리는 그대로)
	e.phase_invuln = maxf(e.phase_invuln, ph.invuln_time)  # 광폭 외침 무적(1.2초)을 줄이지 않게
	if e.poise:  # 단계마다 휘청 게이지를 키우고, 격노면 잠깐 휘청 면역
		e.poise.gauge_max *= ph.stagger_gauge_mult
		if BossFrame.of(e) == null:  # 보스 틀은 휘청 면역 없음
			e.poise.immune_left = maxf(e.poise.immune_left, ph.stagger_immune)
	var stg := BossStaging.of(e)
	var sp := e.get_parent() as EnemySpawner
	if ph.look:  # 바닥 색 입힘 바꾸기 (노량 지옥 "동틀 녘")
		PhaseLook.apply(sp, ph.look, ph.look_fade, e)
	if stg:
		stg.on_phase(ph)  # 한 박자 쉬고 강화 → 부하 (BossFeelData)
		var pm := e.data.boss_feel.phase_mids_by_mode if e.data and e.data.boss_feel else PackedInt32Array()
		if sp and not pm.is_empty() and BossFrame.of(e) == null:  # 단계 넘김마다 중간 우두머리 (지옥 손잡이, 기본 꺼짐, 보스 틀은 광폭 때만)
			BossFrenzyRoar.queue_mids(e, pm[clampi(sp.difficulty_mode, 0, pm.size() - 1)])
	elif sp:
		for i in ph.summon.size():
			var off := Vector2.from_angle(TAU * i / maxf(ph.summon.size(), 1)) * (e.body_radius * e.size_mult + 120.0)
			var r := off.length()
			sp.warn_spawn(ph.summon[i], sp.safe_point(e.global_position + off, e.global_position, r, r + 80.0), false, i * sp.group_spread)  # 벽 속 소환 방지 (Codex 3ceebe3), 한 프레임에 몰리지 않게
		sp.breather.emit(false)  # 쌓인 강화를 연다
	var fb := Feedback.instance
	if fb:
		if not BigMoment.fire(&"phase"):  # 큰 순간 시험판: 낮은 북 + 징 + 진동 + 음악 낮춤
			fb.play(&"gugak_kill", 0.0)  # 북·징 (파일이 있을 때만)
			fb.play(&"confirm_big", 0.0)
		fb.add_trauma(fb.feel.poise_trauma)
		if fb.fx and ph.seal_label != "":
			fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * 2.0), ph.seal_label, Ink.SEAL)
			if ph.seal_art and not EnemyAttackFx.phase_burst(e):  # 인장 자리엔 제 붓 그림 (붉은 인장은 그림 벌 없는 적만)
				fb.fx.add_fall(ph.seal_art, e.global_position + Vector2(0, -260), e.global_position, 0.3, 180.0, 90.0)  # 낙인은 똑바로 선 채 떨어진다
