class_name MainWiring
extends RefCounted
## Main._ready 뒤쪽: 판 부품끼리 신호를 잇는다 (강화 고르기·판 끝·영웅 쓰러짐·생성기 처치·숨 고르기·물결 회복·구역 넘기,
## HUD에 판 상태·성능·진행·전장·생성기). 판 상태(GameState)를 만든 뒤에 부른다.
## main.gd에서 나눔 (400줄, 동작 같음).


static func connect_run(m: Node) -> void:
	var player: Player = m.player
	var spawner: EnemySpawner = m.spawner
	var hud: Hud = m.hud
	if m.seal_choice:
		m.seal_choice.chosen.connect(Callable(m, &"_on_upgrade_chosen"))
	m.state = GameState.new(m.survive_time)
	m.state.ended.connect(Callable(m, &"_on_ended"))
	FrameLog.attach(m)  # 느린 프레임 기록 (디버그 빌드만)
	TestToggles.apply()  # 손맛 비교 스위치 고른 값 (시험판만)
	PhysicsCatchup.apply()  # 밀린 물리 따라잡기 걸음 수 (파일 값 4)
	FrameCap.apply()  # 120Hz 화면이면 그리기를 60으로 고르게 (12-22)
	FrameCapWatch.attach(m)  # 화면 주사율이 판 도중 바뀌어도 (폴드 접고 펴기) 다시 맞춘다
	FoldCamera.attach(m)  # 멈춘 채 폴드를 접고 펴도 카메라가 새 화면 가운데에 (12-29)
	ScreenAwake.attach(m)  # 화면 꺼짐 막기는 싸우는 동안만 (12-24)
	EarphoneWatch.attach(m)  # 이어폰이 빠지면 소리를 끄고 멈춘다 (안드로이드만, 12-24)
	FocusWatch.attach(m)  # 알림창·화면 나누기로 초점을 잃으면 멈춘다 (안드로이드만, 12-25)
	TouchLog.attach(m)  # 손가락 기록 (디버그 빌드만, 12-23)
	HitRecordLog.attach(m)  # 맞은 기록 + 맞은 까닭 표시 (디버그 빌드만)
	if player:
		HurtCue.attach(m, player)  # 맞은 순간: 세상이 먹빛으로 가라앉음 (12-25)
		HeroOcclusion.attach(m, player)  # 큰 적 뒤로 들어간 영웅: 적이 덮고 영웅 자리를 보인다 (스위치 '가림 처리', 12-17)
	if hud:
		m.hero_lines = HeroLineView.attach(m)  # 영웅 머리 위 한 줄 대사
		hud.summon_button = HomeSummonButton.attach(m)  # 원정 전장: 주인 영웅 부르기 단추
		AllyCallButton.attach(m)  # 아군 장면 부르기 단추 (12-17, 판에 역사 장면이 있을 때만 보임)
		OffscreenShotCue.attach(hud, player)  # 화면 밖 쏘기 예고 쐐기 (12-07)
		BehindTell.attach(hud, player)  # 등 뒤 예고 알림: 뒤 반원에서 예고를 시작한 적 쪽으로 금 붓 획 (12-07)
		SynergyBanner.attach(hud)  # 강화 패 짝이 맞은 순간 위쪽 띠
		BranchLockBanner.attach(hud)  # 갈래가 잠기는 순간 큰 붓글씨 띠 (12-14)
		m.coach_screen = CoachScreen.attach(hud, m.get_node_or_null("TouchController") as TouchController)  # 조작 안내 화면 (처음 한 번)
		var tip := FirstTimeTip.attach(hud, func() -> bool: return m.tutorial_director != null and m.tutorial_director.running())  # 처음 한 번 뜨는 안내 띠
		var banner := m.get_node_or_null(^"HUD/BossBanner") as BossBanner
		if banner:
			tip.covered = func() -> bool: return banner.scene_up(m.hero_lines) or hud.stage_title_alpha() > 0.0 or hud.wave_banner_showing()  # 전장 제목·물결 띠도 먼저
		_connect_tips(m)
	if player and player.health:
		player.health.died.connect(func(_e: Node) -> void: DeathBeat.start(m, m.state, player))  # 쓰러지는 순간 한 박자 뒤 결과창 (16.1)
	if spawner:
		spawner.enemy_killed.connect(Callable(m, &"_on_enemy_killed"))
		spawner.boss_spawned.connect(func(_b: Enemy) -> void: m.music_cue(&"boss"))
		spawner.hold_check = Callable(m, &"is_choosing")  # 물결 모드: 강화 고르는 동안 다음 물결을 기다린다
		spawner.breather.connect(Callable(m, &"_on_breather"))
		spawner.wave_healed.connect(Callable(m, &"_on_wave_healed"))
		ZoneHop.attach(m)  # 구역 건너뛰기 (무대 zones가 둘 이상일 때만, hold_check를 이어 받는다)
	if hud:
		hud.state = m.state
		hud.perf = m.perf
		hud.progress = m.progress
		m.progress.leveled_up.connect(hud.on_level_up)
		m.progress.scored.connect(hud.on_scored)
		hud.stage = m.run_config.stage if m.run_config else null
		hud.spawner = spawner
		if spawner:
			spawner.wave_announce.connect(hud.on_wave_announce)


## 처음 안내(FirstTimeTip)가 기다리는 일들을 잇는다: 걸음 기운이 처음 찼을 때·써 봤을 때, 무력화 막대가 있는 첫 우두머리, 세종·사임당의 첫 정예.
static func _connect_tips(m: Node) -> void:
	var sc := m.player.get_node_or_null("SkillCaster") as SkillCaster if m.player else null
	if sc and sc.dash_auto and sc.dash_auto.walk:
		sc.dash_auto.walk.filled.connect(func() -> void: FirstTimeTip.notify(&"walk_filled"))
		sc.dash_auto.walk.spent_full.connect(func() -> void: FirstTimeTip.notify(&"walk_spent"))
	if m.spawner:
		m.spawner.boss_spawned.connect(func(b: Enemy) -> void:
			if BossBreak.ratio(b) >= 0.0:  # 무력화 막대가 있는 우두머리만
				FirstTimeTip.notify(&"boss_break"))
		m.spawner.elite_spawned.connect(func(_e: Enemy) -> void:
			if m.player and m.player.hero and AimKeep.mode(m.player.hero.attack) == AimKeep.Mode.FULL and AimKeepData.get_default().tap_pad_px > 0.0:
				FirstTimeTip.notify(&"foe_pick"))  # 세종·사임당: 졸병 사이 센 적이 처음 섞일 때
