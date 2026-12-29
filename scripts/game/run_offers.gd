class_name RunOffers
extends RefCounted
## 판 안 강화 고르기 흐름 (Main): 처치 → 점수·큰 변형 대기, 숨 고르기 → 적립 카드 계획, 대기 중인 고르기 열기
## (큰 변형 → 레벨업 순), 고른 패 적용 (여러 단계). 상태(major_pending·break_picks·levels·progress·build)는 Main에.
## main.gd에서 나눔 (400줄, 동작 같음). Main의 _on_enemy_killed·_on_breather·_offer_next·_on_upgrade_chosen·pick_gain은 여기로 넘긴다.


static func on_enemy_killed(m: Node, e: Enemy) -> void:
	if TutorialSparring.is_practice(e):
		return  # 연습 허수아비는 처치 수에 넣지 않는다
	m.state.add_kill()
	if e.data and e.data.is_boss:
		m.state.boss_retreated = e.data.defeat_retreat
		var hunt := FoeHuntRun.of(m) if FoeHunt.on() else null
		if hunt:  # 적장 사냥: 칸의 적장이 모두 쓰러져야 끝난다 (대장이 둘일 수 있다)
			hunt.commander_down(e)
		else:
			WinHold.take(m)  # 이김은 지금 저장, 연출은 그 뒤 (연출 중에 나가거나 꺼져도 남게)
			BossStaging.finish(e, func() -> void: HeroVictory.play(m, m.player, m.state.boss_defeated))  # 처치 연출 → 영웅 승리 동작 → 승리
	if e.data == null or not m.state.is_playing():
		return
	var in_boss := BossNoCards.fighting(m)  # 대장 싸움 중엔 창을 안 연다 (12-23)
	if e.data.is_elite and (not in_boss or BossNoCards.keeps_major(m)):
		m.major_pending += 1
	if e.data.is_elite or e.data.boss_feel != null:  # 중간 우두머리 쓰러짐을 다 본 뒤에 패·안내 (SceneBeat)
		SceneBeat.hold(Feedback.feel_data().elite_beat)
	m.levels.on_kill(e, m.spawner.xp_mult() if m.spawner else 1.0)
	if not in_boss and not m.is_choosing() and not one_pick(m) and (m.spawner == null or m.spawner.can_offer()):  # 물결 싸움 중엔 물결 끝까지 쌓아 둔다
		offer_after_beat(m)


## 숨 고르기 (물결 끝·보스 단계): 물결 끝이면 마지막 처치 슬로모션, 그리고 쌓인 강화.
static func on_breather(m: Node, slowmo: bool) -> void:
	if slowmo and m.is_inside_tree():
		var f := Feedback.feel_data()
		GameTime.stop_world(m.get_tree(), f.wave_end_slow_time + f.wave_end_slow_back, f.wave_end_slow_scale, f.wave_end_slow_back, false, 0.0, &"wave_end")
		SceneBeat.hold(f.wave_end_beat)  # 슬로·먹 번짐·'물결 끝' 글을 본 뒤 패
		if SceneBeat.busy():
			if m.hud and m.spawner and m.spawner.waves:
				m.hud.on_wave_clear(m.spawner.waves.index)
			HurtVignette.spread_all(m.get_tree(), f.wave_end_beat, f.wave_end_ink)
	if m.state.is_playing() and BossNoCards.fighting(m):
		BossNoCards.on_breather(m)
		return
	if m.state.is_playing() and not m.is_choosing():
		var last: bool = m.spawner != null and m.spawner.waves != null and m.spawner.waves.phase == WaveRunner.Phase.BOSS_WAIT
		m.break_picks = m.levels.plan_break(last) + m.major_pending  # 적립 카드: 한 번에 최대 2번 (넘치면 합침), 보스 직전엔 전부. 큰 변형은 따로
		if m.hud:
			m.hud.cards_used(LevelRules.used(m.levels.gains))
		offer_after_beat(m)


## 원인 장면 박자(SceneBeat)가 끝난 뒤 offer_next. 박자가 없으면(시뮬·박자 없음) 바로. 기다리는 동안은 고르는 중으로 친다
## (Main.offer_wait → is_choosing: 다음 물결·구역 화살이 패보다 먼저 나오지 않게). 끝은 main이 매 프레임 poll_beat로 본다
## (판 시계라 멈춤·앱 내림 동안 안 끝남 — 예전 SceneTree 타이머는 실제 시각, 18.8 Codex high).
static func offer_after_beat(m: Node) -> void:
	if SceneBeat.left() <= 0.0 and not falling(m) or not m.is_inside_tree():
		m.offer_wait = false
		offer_next(m)
		return
	m.offer_wait = true


## 죽는 한 대를 쥔 짧은 창(LateDodge)인가: 이때 패를 열면 고르고 나서 쓰러진다. 창이 지난 뒤 살아 있으면 연다.
static func falling(m: Node) -> bool:
	var p := MetaRef.valid(m.get("player")) as Player
	return p != null and p.late.fatal()


## 매 프레임 (main._process): 박자를 기다리던 패가 있고 박자가 끝났으면 연다.
static func poll_beat(m: Node) -> void:
	if m.offer_wait and not SceneBeat.busy() and not falling(m):
		m.offer_wait = false
		if m.state.is_playing():
			offer_next(m)


## 물결 모드인지: 싸움 중엔 고르지 않고 숨 고르기에서 적립 카드를 고른다 (횟수는 break_picks, 단계 수는 pick_gain).
static func one_pick(m: Node) -> bool:
	return m.spawner != null and m.spawner.waves != null and m.spawner.waves.data.one_pick_per_break


static func pick_gain(m: Node, major: bool) -> int:
	return 1 if major or not one_pick(m) else m.levels.current_gain(maxi(m.spawner.waves.data.pick_stacks, 1))


## 이 판은 보통 패를 다 고른 뒤에 큰 변형 (대장 바로 직접 고르기, RushPath.by_hand).
const MAJORS_LAST := &"majors_last"


## 대기 중인 고르기를 연다: 방금 다 찬 기술의 변형 손(FormSides.owed) → 큰 변형(정예) → 레벨업 순. 큰 변형이 없으면 (두 줄 셈 SkillRows) 이번 숨의
## 보통 패를 먼저 고르고 다시 본다. 그래도 안 되면 정예의 몫은 보통 패 고르기 한 번이 된다 (12-25, 몫이 사라지지 않게).
static func offer_next(m: Node) -> void:
	var seal: SealChoice = m.seal_choice
	var player: Player = m.player
	var build: RunBuild = m.build
	var progress: RunProgress = m.progress
	if seal == null or player == null or build.hero == null or BossNoCards.fighting(m):  # 대장 싸움 중엔 어느 길로도 안 연다
		return
	var count: int = m.run_config.choice_count if m.run_config else 3
	var one := one_pick(m)
	var owed := FormSides.owed(build) != &""  # 방금 다 찬 기술의 변형 손: 몫이 없어도 다른 고르기보다 먼저 한 번 (12-27)
	if one and m.break_picks <= 0 and not owed:
		return
	if m.major_pending > 0 and not owed:
		var majors := FormPick.roll(build.hero.major_pool, m.rng, progress.stacks, count, build.hero.upgrade_pool) if build.hero.major_pool else []  # 형: 한 기술의 형 둘
		var normals_left: bool = one and m.break_picks > m.major_pending
		if not majors.is_empty() and not (normals_left and m.has_meta(MAJORS_LAST)):
			seal.open(majors, player.global_position, true, progress.stacks)
			return
		if CardFree.on and not SkillRows.on(build.hero):  # 곁 모드: 다 익혔으면 그 몫을 버린다 (예전 그대로)
			if one:
				m.break_picks = maxi(m.break_picks - m.major_pending, 0)
			m.major_pending = 0
			if one and m.break_picks <= 0:
				return
		elif not normals_left:
			m.major_pending -= 1
			if one:  # break_picks에는 이미 들어 있다: 한 단계짜리 고르기 하나로
				m.levels.gains.append(1)
			else:
				progress.pending += 1
	if progress.pending > 0 or one or owed:  # 물결 모드: 숨 고르기 계획(break_picks)만큼
		var pool := build.hero.upgrade_pool
		var choices: Array[UpgradeDef] = []  # 빈 배열 리터럴은 타입이 없어 삼항식에 쓰면 오류
		if pool:
			choices = pool.roll(m.rng, progress.stacks, count, func(u: UpgradeDef) -> bool:
				return UpgradeEffect.useful(build, u) and not build.card_capped(u, 1))  # 상한에 닿은 헛된 패, 한 장만 더해도 난이도 맨 위 단계를 넘기는 패는 빼고
			if CardFree.on and choices.is_empty() and build.hero.major_pool and not owed:  # 곁 모드: 일반 패를 다 익혔으면 남은 큰 변형 (모든 패 끝까지, 12-23)
				var rest := FormPick.roll(build.hero.major_pool, m.rng, progress.stacks, count, pool)
				if not rest.is_empty():
					if not CardAuto.take(m, rest, true):
						seal.open(rest, player.global_position, true, progress.stacks)
					return
			if SurvivalSpawn.on(m):  # 끝없는 싸움: 기본 보상 패(약초 꾸러미 = 회복) 없음, 다 익히면 고르기 창 없이 계속 싸움 (메인 12-22)
				SurvivalSpawn.note_cards(m, choices.is_empty())
			elif CardFree.on:
				pass  # 적장 사냥: 기본 보상 패로 채우지 않는다. 남은 장수만 보이고, 다 익혔으면 창 없이 이어 간다 (메인 12-27)
			else:
				choices = FillerCards.top_up(choices, count, m.rng)  # 패가 모자라거나 바닥나면 기본 보상 패 (12-15 '나')
		if not choices.is_empty() or owed:
			build.free_hand = owed
			if FormSides.mix(build, choices) == &"":  # 변형 (32): 완성한 기술의 손은 [쓸어버리기, 몰아치기, 평소 패]. 겹치면 변형이 먼저
				PairCards.mix(build, progress.stacks, choices, m.rng, CardFree.on and not SurvivalSpawn.on(m))  # 짝패 (32): 세 장 가운데 한 장
			if not CardAuto.take(m, choices, false):
				seal.open(choices, player.global_position, false, progress.stacks, 1 if owed else pick_gain(m, false))
			return
		progress.pending = 0


## 판 맨 처음 강화 패: 지난 판의 가르침 (DefeatLesson, 물음에서 고른 lesson장) + 다시 하기 덤 extra장 (RunConfig.replay_picks).
## 조작 안내의 연습 패와 같은 길 (적립 → 숨 고르기처럼 고름). 한 화면에 한 장씩, 고르면 다음 화면 (on_upgrade_chosen → offer_next).
static func offer_lesson(m: Node, lesson: int = 1, extra: int = 0) -> void:
	var n := maxi(lesson, 0) + maxi(extra, 0)
	if n <= 0 or not m.state.is_playing() or m.seal_choice == null or m.is_choosing():  # 다른 패 화면이 떠 있으면 건너뜀 (그 화면에 한 줄을 붙이지 않게)
		return
	if one_pick(m):  # 물결 모드: 숨 고르기처럼 한 장씩 n번 (레벨 적립은 건드리지 않는다)
		if m.levels:
			var p0: int = m.progress.pending
			m.levels.plan_break(false)  # 숨 고르기와 같은 준비 (막기 다시 채움 등)
			m.progress.pending = p0
			var g: Array[int] = []
			for i in n:
				g.append(1)  # 판 맨 처음 패는 한 단계씩 (합치지 않고 화면을 n번)
			m.levels.gains = g
		m.break_picks = maxi(m.break_picks, n)
	else:
		m.progress.pending += n  # 물결 없는 판: 대기 n개를 offer_next가 연다
	offer_next(m)
	if lesson > 0 and m.is_choosing() and m.seal_choice.cards:  # 이번에 연 첫 화면에만 (아무것도 안 열렸으면 다음 평소 패에 한 줄이 남지 않게)
		m.seal_choice.cards.headline = DefeatLesson.HEADLINE


## 판 시작 (2026-12-04 사용자 "시작할 때 먼저 패를 받으시겠습니까? 몇 장 받을지도 고르게"): 받을 수 있는 패(max_n, 연패 수)가 있으면
## 물음 한 장 (LessonAsk: '받지 않기'·'1장'…'max_n장'). 고른 수만큼만 패 화면 (덤은 main이 물을 때 0). 받을 것이 없으면 묻지 않고 덤만.
static func ask_lesson(m: Node, max_n: int, extra: int) -> void:
	if max_n <= 0:
		offer_lesson(m, 0, extra)
		return
	var layer := CanvasLayer.new()
	layer.layer = 6  # 패 화면(5) 위
	m.add_child(layer)
	var ask := LessonAsk.new()
	layer.add_child(ask)
	m.lesson_ask = ask
	ask.answered.connect(func(k: int) -> void: on_lesson_answer(m, k, extra), CONNECT_ONE_SHOT)
	ask.open(max_n)


static func on_lesson_answer(m: Node, k: int, extra: int) -> void:
	m.lesson_skipped = k <= 0  # 안 받고 이기면 기록만 (DefeatLesson.record)
	Feedback.ui()
	if m.state.is_playing():
		offer_lesson(m, k, extra)


static func on_upgrade_chosen(m: Node, u: UpgradeDef, major: bool) -> void:
	var build: RunBuild = m.build
	var progress: RunProgress = m.progress
	if not SoundSlots.play_key(SoundSlots.CARD_SEAL):
		Feedback.ui()
	var lock0 := BranchLock.locked(build.hero.upgrade_pool, progress.stacks) if build.hero else &""  # 잠기는 순간 (12-14)
	var free := build.free_hand  # 다 찬 순간의 변형 손: 적립·횟수를 쓰지 않는다
	build.free_hand = false
	build.apply(u)
	if u is FillerCard:
		(u as FillerCard).use(m.player)  # 기본 보상: 판 안에서 바로 (체력·덧막기)
	if major:
		if CardFree.on and m.major_pending <= 0:  # 곁 모드: 경지 오름 몫으로 낸 큰 변형 → 그 몫을 쓴다 (한 번에 줄줄이 나오지 않게)
			if m.levels.gains.is_empty():
				progress.pending = maxi(progress.pending - 1, 0)
			else:
				m.levels.consume()
		m.major_pending = maxi(m.major_pending - 1, 0)
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
	elif free:
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
	else:
		var gain := pick_gain(m, false)
		var held := int(progress.stacks.get(u.id, 0))
		var top := BranchLock.top(build.hero.upgrade_pool, u, progress.stacks)  # 고르기 전 값 (이 고르기로 잠겨도 패 글이 말한 단계까지만, 독립 검토)
		if m.levels.gains.is_empty():
			progress.record_choice(u)  # 옛 방식 (레벨 규칙 없음): 레벨업 대기 하나를 쓴다
		else:
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1  # 카드는 숨 고르기 계획 때 이미 썼다
		for i in mini(gain, top - int(progress.stacks.get(u.id, 0)) + 1) - 1:  # 한 번에 여러 단계
			if build.card_capped(u, 1):  # 합친 고르기도 난이도 맨 위 단계 문턱 앞에서 멈춘다 (보통 3단계까지)
				break
			build.apply(u)
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		m.levels.consume()
		var rest := gain - (int(progress.stacks.get(u.id, 0)) - held)
		if rest > 0 and one_pick(m):  # 합친 손에서 못 켠 몫(줄이 먼저 참·짝패·변형·채움 패)은 버리지 않고 바로 다음 손 하나로 돌려준다 (30, 12-27). 손마다 적어도 하나는 쓰니 몫만큼에서 끝난다
			m.levels.gains.push_front(rest)
			m.break_picks += 1
	if build.hero:
		BranchLockBanner.note(build.hero.upgrade_pool, lock0, BranchLock.locked(build.hero.upgrade_pool, progress.stacks))
	if not free:
		m.break_picks = maxi(m.break_picks - 1, 0)
	if m.state.is_playing():
		offer_next(m)
