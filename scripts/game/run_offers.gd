class_name RunOffers
extends RefCounted
## 판 안 강화 고르기 흐름 (Main): 처치 → 점수·큰 변형 대기, 숨 고르기 → 적립 카드 계획, 대기 중인 고르기 열기
## (큰 변형 → 레벨업 순), 고른 패 적용 (여러 단계). 상태(major_pending·break_picks·levels·progress·build)는 Main에.
## main.gd에서 나눔 (400줄, 동작 같음). Main의 _on_enemy_killed·_on_breather·_offer_next·_on_upgrade_chosen·pick_gain은 여기로 넘긴다.


static func on_enemy_killed(m: Node, e: Enemy) -> void:
	m.state.add_kill()
	if e.data and e.data.is_boss:
		BossStaging.finish(e, func() -> void: HeroVictory.play(m, m.player, m.state.boss_defeated))  # 처치 연출 → 영웅 승리 동작 → 승리
	if e.data == null or not m.state.is_playing():
		return
	if e.data.is_elite:
		m.major_pending += 1
	m.levels.on_kill(e, m.spawner.xp_mult() if m.spawner else 1.0)
	if not m.is_choosing() and not one_pick(m) and (m.spawner == null or m.spawner.can_offer()):  # 물결 싸움 중엔 물결 끝까지 쌓아 둔다
		offer_next(m)


## 숨 고르기 (물결 끝·보스 단계): 물결 끝이면 마지막 처치 슬로모션, 그리고 쌓인 강화.
static func on_breather(m: Node, slowmo: bool) -> void:
	if slowmo and m.is_inside_tree():
		var f := Feedback.feel_data()
		GameTime.stop(m.get_tree(), f.wave_end_slow_time + f.wave_end_slow_back, f.wave_end_slow_scale, f.wave_end_slow_back)
	if m.state.is_playing() and not m.is_choosing():
		var last: bool = m.spawner != null and m.spawner.waves != null and m.spawner.waves.phase == WaveRunner.Phase.BOSS_WAIT
		m.break_picks = m.levels.plan_break(last) + m.major_pending  # 적립 카드: 한 번에 최대 2번 (넘치면 합침), 보스 직전엔 전부. 큰 변형은 따로
		if m.hud:
			m.hud.cards_used(LevelRules.used(m.levels.gains))
		offer_next(m)


## 물결 모드인지: 싸움 중엔 고르지 않고 숨 고르기에서 적립 카드를 고른다 (횟수는 break_picks, 단계 수는 pick_gain).
static func one_pick(m: Node) -> bool:
	return m.spawner != null and m.spawner.waves != null and m.spawner.waves.data.one_pick_per_break


static func pick_gain(m: Node, major: bool) -> int:
	return 1 if major or not one_pick(m) else m.levels.current_gain(maxi(m.spawner.waves.data.pick_stacks, 1))


## 대기 중인 고르기를 연다: 큰 변형(정예) → 레벨업 순. 고를 것이 없으면 그 대기를 버린다.
static func offer_next(m: Node) -> void:
	var seal: SealChoice = m.seal_choice
	var player: Player = m.player
	var build: RunBuild = m.build
	var progress: RunProgress = m.progress
	if seal == null or player == null or build.hero == null:
		return
	var count: int = m.run_config.choice_count if m.run_config else 3
	var one := one_pick(m)
	if one and m.break_picks <= 0:
		return
	if m.major_pending > 0:
		var majors := build.hero.major_pool.roll(m.rng, progress.stacks, count) if build.hero.major_pool else []
		if not majors.is_empty():
			seal.open(majors, player.global_position, true, progress.stacks)
			return
		if one:  # 큰 강화가 다 찼다: 그 몫으로 센 고르기를 빼야 패가 한 장 더 나오지 않는다
			m.break_picks = maxi(m.break_picks - m.major_pending, 0)
		m.major_pending = 0
		if one and m.break_picks <= 0:
			return
	if progress.pending > 0 or one:  # 물결 모드: 숨 고르기 계획(break_picks)만큼
		var pool := build.hero.upgrade_pool
		var choices: Array[UpgradeDef] = []  # 빈 배열 리터럴은 타입이 없어 삼항식에 쓰면 오류
		if pool:
			choices = pool.roll(m.rng, progress.stacks, count, func(u: UpgradeDef) -> bool:
				return UpgradeEffect.useful(build, u) and not build.card_capped(u, 1))  # 상한에 닿은 헛된 패, 한 장만 더해도 난이도 맨 위 단계를 넘기는 패는 빼고
		if not choices.is_empty():
			seal.open(choices, player.global_position, false, progress.stacks, pick_gain(m, false))
			return
		progress.pending = 0


## 판 맨 처음 강화 패: 지난 판의 가르침 (DefeatLesson, 연패 수만큼 lesson장) + 다시 하기 덤 extra장 (RunConfig.replay_picks).
## 조작 안내의 연습 패와 같은 길 (적립 → 숨 고르기처럼 고름). 한 화면에 한 장씩, 고르면 다음 화면 (on_upgrade_chosen → offer_next).
## 이 화면들엔 '받지 않고 시작' 단추 (on_lesson_skipped). 맨 처음 패 화면만 (lesson_left), 큰 변형·숨 고르기 패엔 없음.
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
	m.lesson_left = n
	offer_next(m)
	if lesson > 0 and m.is_choosing() and m.seal_choice.cards:  # 이번에 연 첫 화면에만 (아무것도 안 열렸으면 다음 평소 패에 한 줄이 남지 않게)
		m.seal_choice.cards.headline = DefeatLesson.HEADLINE
	_lesson_skip_button(m)


## 맨 처음 패 화면이 떠 있으면 건너뛰기 단추를 단다 (닫으면 UpgradeCards.close가 지운다).
static func _lesson_skip_button(m: Node) -> void:
	if m.lesson_left > 0 and m.is_choosing() and m.seal_choice.cards:
		m.seal_choice.cards.skip_label = DefeatLesson.SKIP_LABEL
	elif m.lesson_left > 0 and not m.is_choosing():
		m.lesson_left = 0  # 열 패가 없었다


## '받지 않고 시작': 남은 맨 처음 패를 모두 버리고 바로 시작 (적립·경지는 건드리지 않음). 이긴 기록에 남긴다.
static func on_lesson_skipped(m: Node) -> void:
	if m.lesson_left <= 0:
		return
	var left: int = m.lesson_left
	m.lesson_left = 0
	m.lesson_skipped = true
	if one_pick(m):
		m.break_picks = maxi(m.break_picks - left, 0)
		if m.levels:
			m.levels.gains = []
	else:
		m.progress.pending = maxi(m.progress.pending - left, 0)
	Feedback.ui()
	m.seal_choice.close()
	if m.state.is_playing():
		offer_next(m)  # 맨 처음 패 말고 남은 것이 있으면 (보통 없음)


static func on_upgrade_chosen(m: Node, u: UpgradeDef, major: bool) -> void:
	var build: RunBuild = m.build
	var progress: RunProgress = m.progress
	Feedback.ui()
	build.apply(u)
	if major:
		m.major_pending = maxi(m.major_pending - 1, 0)
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
	else:
		var gain := pick_gain(m, false)
		if m.levels.gains.is_empty():
			progress.record_choice(u)  # 옛 방식 (레벨 규칙 없음): 레벨업 대기 하나를 쓴다
		else:
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1  # 카드는 숨 고르기 계획 때 이미 썼다
		for i in mini(gain, u.max_stacks - int(progress.stacks.get(u.id, 0)) + 1) - 1:  # 한 번에 여러 단계
			if build.card_capped(u, 1):  # 합친 고르기도 난이도 맨 위 단계 문턱 앞에서 멈춘다 (보통 3단계까지)
				break
			build.apply(u)
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		m.levels.consume()
	m.break_picks = maxi(m.break_picks - 1, 0)
	if not major and m.lesson_left > 0:
		m.lesson_left -= 1
	if m.state.is_playing():
		offer_next(m)
		_lesson_skip_button(m)
