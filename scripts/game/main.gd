extends Node2D
## 전투 씬 연결: 한 판(런) 진행, 처치·경험치·레벨업 선택, 보스 처치 승리, 게임오버, 탭하여 재시작.

@export var player: Player
@export var spawner: EnemySpawner
@export var hud: Hud
@export var survive_time: float = 60.0
## 런 규칙 (경험치·보스 시각). 있으면 survive_time 등을 이 값으로 덮어쓴다.
@export var run_config: RunConfig
var _difficulty_auto: bool = false
## 레벨업·정예 보상 고르기 (전장에 인장, 게임은 멈추지 않고 느려진다).
@export var seal_choice: SealChoice
## 고를 수 있는 영웅. 둘 이상이면 앱을 켠 뒤 첫 판 전에 고르기 화면.
@export var heroes: Array[HeroData] = []
@export var hero_select: HeroSelect
## 전장 고르기 (영웅 다음, 판이 끝나면 다시). StartFlow가 연다.
@export var stage_select: StageSelect
## 인트로(입장 단추). 앱을 켠 뒤 한 번만.
@export var title_screen: TitleScreen
## 고를 수 있는 무대 (역사 연표 순). 둘 이상이면 영웅 다음에 고르기 화면.
@export var stages: Array[StageTheme] = []
## 입장 뒤 이야기 인트로 (처음 한 번).
@export var story_intro: StoryIntro
## 설정 화면 (톱니 단추). 바뀌면 스킬 단추 등을 바로 반영.
@export var settings: SettingsScreen
var purchase_service: PurchaseService
## 앱을 켜면 입장 화면 앞에 한 번 나오는 오프닝 영상.
@export var opening_video: OpeningVideo
## 첫 판 조작 안내 (끝내기 전엔 적이 나오지 않고 시간도 가지 않는다).
@export var tutorial: TutorialData
@export var tutorial_overlay: TutorialOverlay
## 난이도 곡선: 영웅이 이긴 전장 수만큼 적이 강해진다.
@export var difficulty: DifficultyCurve
var _base_spawn := {}
var tutorial_director: TutorialDirector
## 조작 안내 화면(코치마크): 처음 한 번 + 설정 "다시 보기" (MainWiring이 붙인다).
var coach_screen: CoachScreen
## 영웅 머리 위 한 줄 대사 (HeroLines 데이터).
var hero_lines: HeroLineView
## 깨면 탕약이 나오는 물건들 (무대마다 다름).
@export var breakables: BreakableField
## 결과 화면에서 재시작 입력을 받기까지 대기(초). 연타로 바로 넘어가는 것을 막는다.
@export var restart_delay: float = 0.6

var state: GameState
## 판 전 화면 순서 (입장 → 이야기 → 영웅 → 영웅 이야기 → 판).
var flow: StartFlow
var perf := PerfStats.new()
var progress: RunProgress
## 판 안 레벨: 점수 수집·레벨업 보상·숨 고르기 카드 계획 (RunLevels).
var levels: RunLevels
var build := RunBuild.new()
var rng := RandomNumberGenerator.new()
## 정예 처치로 받을 큰 변형 고르기 대기 수 (레벨업보다 먼저 연다).
var major_pending: int = 0
## 물결 모드: 이번 숨 고르기에 남은 고르기 횟수 (한 번만 고른다).
var break_picks: int = 0
## 장면 끝 박자(SceneBeat)가 끝나길 기다려 패를 열려는 중 (RunOffers.offer_after_beat). 그동안도 고르는 중으로 친다.
var offer_wait: bool = false
## 지난 판의 가르침 (DefeatLesson): 이 판의 key, 판 시작 물음(LessonAsk), 안 받았는지.
var lesson_key: String = ""
var lesson_ask: LessonAsk
var lesson_skipped: bool = false
var _end_time: float = 0.0
## 영웅 고르기 화면이 떠 있어 판이 아직 시작되지 않음.
var waiting_pick: bool = false


func _ready() -> void:
	# 결과 화면에서 재시작 입력을 받으려면 Main은 일시정지 중에도 돌아야 한다.
	# 게임 오브젝트는 일시정지되도록 명시한다 (INHERIT면 Main의 ALWAYS를 물려받음).
	process_mode = Node.PROCESS_MODE_ALWAYS
	flow = StartFlow.new(self)
	purchase_service = PurchaseService.shared(get_tree())  # 전체판 구매 (앱에 하나, 규칙이 켜진 판에서만 Play에 연결)
	if stage_select:
		stage_select.purchase_service = purchase_service
	if settings:
		settings.changed.connect(_on_settings_changed)
		settings.closed.connect(_on_settings_closed)
		settings.opened.connect(func() -> void: settings.exit_mode = flow.exit_mode())
		SettingsCover.attach(self)  # 패 고르는 중에 열어도 설정이 위에 보이게
		settings.exit_confirmed.connect(func(mode: StringName) -> void: flow.exit(mode))
	# 이전 판의 히트스톱·예고 공격 슬롯이 남지 않게 초기화.
	GameTime.reset()
	FinisherBite.reset()
	EnemyFling.reset()  # 졸병 날리기 주사위·간격을 판마다 처음부터 (같은 씨앗 같은 판)
	EnemyLeap.reset()  # 뛰기·땅굴 예고 동시 상한 셈 (앞 판이 넘어오지 않게)
	SceneBeat.reset()  # 장면 끝 박자 (지난 판 것이 남지 않게)
	BossShake.reset()  # 떨쳐내기 풀벌레 기록 (시뮬·앞 판 것이 남지 않게, 18.8 Codex)
	ArrowDeflect.reset()  # 일제 사격 되날림 수·'튕겨내기' 처음 한 번 글을 판마다 (검토: 앱을 켤 때 한 번만 뜨던 것)
	EnemyAttack.active_windups = 0
	EnemyAttack.volley_windups = 0
	add_child(FightClock.new())  # 싸움 시계: 멈춤·백그라운드 동안 안 흐름 (EnemyAttack.now_sec, 18.4 Codex high)
	for c in get_children():
		if not (c is CanvasLayer):
			c.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().paused = false
	if run_config:
		run_config = run_config.duplicate()  # 씬이 물려 준 자원은 캐시에서 모두 같다: StageApply가 쓰는 stage가 다음 판·다음 시험으로 새지 않게 이 판 몫으로
		_difficulty_auto = run_config.difficulty_level < 0  # 시험이 직접 정한 값이 아니면 판마다 고른 난이도를 따른다
		survive_time = run_config.survive_time
		if spawner:
			spawner.boss_time = run_config.boss_time
			spawner.ramp_time = run_config.ramp_time
	if GameSettings.hero_cleared.is_empty() and not GameSettings.cleared_stages.is_empty():  # 옛 저장: 영웅별로 옮김
		CampaignProgress.migrate(heroes, GameSettings.cleared_stages, GameSettings.hero_cleared)
	progress = RunProgress.new(run_config)
	levels = RunLevels.new(self)
	var saved := hero_by_id(GameSettings.hero_id)
	if player and saved and saved != player.hero:
		player.change_hero(saved)
	if run_config and run_config.stage == null and not stages.is_empty():
		run_config.stage = StageShelf.first(self, RunPick.card_by_id(self, RunPick.run_stage_id(self)), not flow.ready_to_run())
	_apply_difficulty()  # 저장된 영웅으로 바꾼 뒤: 난이도 열림은 영웅마다 (DifficultyUnlock)
	if spawner and run_config:
		spawner.elite_times = run_config.elite_times
	FightRng.new_run()  # 항아리처럼 판마다 다른 것의 씨앗 (다시 하기 = 장면을 새로 엶)
	StageApply.stage(self, run_config.stage if run_config else null)
	MainWiring.connect_run(self)  # 판 상태(GameState)를 만들고 강화·판 끝·쓰러짐·생성기·HUD 신호를 잇는다
	_start_flow()


## 안드로이드 뒤로 가기 (project.godot quit_on_go_back=false): 앱을 끄지 않고 설정을 열고 닫는다.
## 판이 나무에서 빠지면 판 밖 성장 배율(정적 HeroGrowth.run_damage_mult)도 되돌린다 — 다음 판은 begin_run에서 다시 정하지만,
## 그 사이 Main 없이 피해를 재는 시험이 앞 판의 배율(깬 전장 1개 = 1.08)을 물려받지 않게.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		BackKey.press(self)  # 맨 위 창부터 닫고, 없으면 설정
	elif what == NOTIFICATION_APPLICATION_PAUSED and flow:
		flow.app_paused()
	elif what == NOTIFICATION_EXIT_TREE:
		GrowthApply.reset()
		EnemyLook.clarity = null  # 어두운 전장의 또렷하게 값이 Main 밖(시험)으로 새지 않게
		EnemyLook.tier_look = null  # 등급 사다리·우두머리 대비색도 (Arena.apply_theme이 전장마다 넣는 전역 값)
		BossInk.stage_color = Color(0, 0, 0, 0)
		StageSmarts.current = null  # 전장 똑똑함도 (StageApply가 판마다 넣는 전역 값)
		EnemyFxSet.stage_now = null  # 무대 원소도
		TelegraphStyleData.stage_fill_mult = 1.0
		TelegraphStyleData.stage_line_mult = 1.0
		LookTier.reset()  # 기술 모습 성장 단계도 (Main 없이 그림 수를 재는 시험이 앞 판 단계를 물려받지 않게)


## 판 전 화면 순서 (StartFlow). 화면이 다 끝나면 begin_run.
func _start_flow() -> void:
	flow.next()


## 판 설정에 고른 난이도(GameSettings)를 적는다: 전장 고르기에서 바꾼 값이 바로 이어지는 판에 닿도록 begin_run에서도 부른다.
func _apply_difficulty() -> void:
	if run_config and _difficulty_auto:
		run_config.difficulty_level = DifficultyList.get_default().level_of(RunPick.open_difficulty_id(self))


## 이번 판 시작: 무대 적용, 성장 준비, 멈춤 풀기, 무대 곡.
func begin_run() -> void:
	_apply_difficulty()
	var here := FoeHunt.stage_for(stage_by_id(run_stage_id()))  # 사냥이면 이 칸의 적장만 남긴 사본: 예열·그림 읽기도 그것만
	StageApply.stage(self, here)
	LookTier.refresh(heroes, player.hero if player else null)  # 기술 모습 성장 단계 (첫 깸 수)
	if hud:
		hud.look_line = ""
	var summon_warm := HomeSummonRules.warm_roots(heroes, player.hero if player else null, run_stage_id())  # 불려 올 영웅 (첫 부르기 멈칫)
	FxWarmup.run(self, player.hero if player else null, here, summon_warm)  # 효과 첫 사용 멈칫을 판 시작 때 미리
	EnemySprite3D.warm_hero(summon_warm[0] if not summon_warm.is_empty() and not FxWarmup.skip.has("extra") else null)  # 3D 몸도 (warm_rigs가 리그를)
	SheetPreload.stage(here)  # 이 전장에서 나올 적 그림만 지금 읽는다 (시트 그림은 처음 쓸 때 읽음, 끊김 12-04)
	DashLookFx.warm(player.hero if player else null)  # 고른 영웅의 내닫기 잔상 그림 (3D 영웅은 구운 그림을 이것만 쓴다)
	ShadowMirror.warm(player.hero if player else null, here)  # 영웅 그림자 사본 (명량 그림자 중간) 구운 동작
	EnemySprite3D.warm_rigs(self)  # 3D 우두머리 첫 그리기를 판 시작에 (등장 끊김 12-08)
	_begin_build()
	levels.begin()
	GameSettings.want_stage_list = false  # 판이 시작됐다 (다시 켜거나 판이 끝나야 다시 목록)
	waiting_pick = false
	get_tree().paused = false
	music_cue(&"stage")  # 다시 시작하면 무대 곡으로 (같으면 이어서)
	var hero_id: StringName = player.hero.id if player and player.hero else &""
	if tutorial and not FoeHunt.on() and SideMode.of(self) == &"" and GameSettings.tutorial_enabled and not GameSettings.tutorial_done and not GameSettings.tutorial_seen(hero_id):
		var shown := tutorial.for_returning(not GameSettings.tutorial_seen_heroes.is_empty() and GameSettings.tutorial_full_for != hero_id)  # 두 번째 영웅부터는 그 영웅만 다른 기술만
		if GameSettings.tutorial_full_for == hero_id:
			GameSettings.tutorial_full_for = &""
		GameSettings.mark_tutorial_seen(hero_id)  # 이 영웅 안내는 뜬 것으로 친다 (도중에 나가도 다음 판에 처음부터 되풀이하지 않는다)
		GameSettings.save_settings()
		tutorial_director = TutorialDirector.new(self)
		SheetPreload.preload_from(shown)  # 연습 상대 그림 (전장 자료 밖이라 판 시작 미리 읽기에 없다)
		tutorial_director.start(shown)
		if coach_screen and not GameSettings.coach_seen and shown == tutorial:  # 처음 한 번(전체 튜토리얼일 때만 — 두 번째 영웅부터 줄인 안내엔 안 뜬다) 조작 안내 화면 (누르면 닫히고 이어진다)
			GameSettings.coach_seen = true
			GameSettings.save_settings()
			coach_screen.open()
			if tutorial_overlay and coach_screen.is_open():  # 아래 조작 안내 띠가 밝힌 기술 단추 위로 비친다: 닫힐 때까지 감춤
				tutorial_overlay.modulate.a = 0.0
				coach_screen.closed.connect(func() -> void: tutorial_overlay.modulate.a = 1.0, CONNECT_ONE_SHOT)
	FoePairs.begin(self)  # 협공: 본편과 적장 사냥
	LandingRead.begin(self)  # 내린 자리 이어 노리기: 어려움·지옥
	if FoeHunt.begin(self):  # 적장 사냥: 넘겨받은 것을 입고, 덤·가르침 패 없이
		GameSettings.replay_start = false
		return
	if tutorial_director == null and BossRush.begin(self):  # 대장 바로 (시험판): 우두머리 기다림에서, 덤·가르침 패 없이
		GameSettings.replay_start = false
		return
	var st_id: StringName = run_config.stage.id if run_config and run_config.stage else &""
	lesson_key = DefeatLesson.key(hero_id, st_id, run_config.difficulty_level if run_config else 0)
	var lesson := DefeatLesson.cards(lesson_key, tutorial_director != null, run_config.lesson_cards if run_config else PackedInt32Array())  # 연패 수만큼 (상한), 첫 물결 전
	var replay := GameSettings.replay_start and tutorial_director == null  # 다시 하기로 시작: 이어서 패를 더 고른다
	GameSettings.replay_start = false
	# 물을 패가 있으면 덤은 없다: 고른 수 = 받는 장 수 (사용자 15판 "2번 죽었는데 3장" — 덤 1장이 따로 붙던 것).
	var extra: int = maxi(run_config.replay_picks, 0) if replay and run_config and lesson <= 0 else 0
	if lesson > 0 or extra > 0:
		_offer_lesson.call_deferred(lesson, extra)  # 장면이 다 선 뒤


func _offer_lesson(lesson: int, extra: int) -> void:
	RunOffers.ask_lesson(self, lesson, extra)  # 받을 패가 있으면 먼저 묻는다 (받지 않기·1~n장)


func _on_settings_changed() -> void:
	music.refresh()  # 노랫소리 켬/끔은 판 중 음악을 바로 바꾼다
	var tc := get_node_or_null("TouchController") as TouchController
	if tc:
		tc.skill_button_enabled = GameSettings.skill_button_enabled


## 설정을 닫으면 그 사이 놓친 손가락 떼기를 잊는다 (멈춘 동안 눌린 채로 남지 않게).
func _on_settings_closed() -> void:
	var tc := get_node_or_null("TouchController") as TouchController
	if tc:
		tc.cancel_all()


## 영웅·전장 찾기 (RunPick).
func playable_heroes() -> Array[HeroData]:
	return RunPick.playable_heroes(self)


## 이번 판 무대: 영웅의 무대 순서에서 지금 차례 (GameSettings.stage_picked는 테스트·디버그용 강제 지정).
func run_stage_id() -> StringName:
	return RunPick.run_stage_id(self)


## 이 영웅의 난이도 단계 = 이 영웅이 처음 이긴 전장 수.
func difficulty_tier() -> int:
	return RunPick.difficulty_tier(self)


func stage_by_id(id: StringName) -> StageTheme:
	return RunPick.stage_by_id(self, id)


func hero_by_id(id: StringName) -> HeroData:
	return RunPick.hero_by_id(self, id)


func _begin_build() -> void:
	if player:
		build.begin(player, player.get_node_or_null("SkillCaster") as SkillCaster,
			player.get_node_or_null("AutoAttack") as AutoAttack)
		GrowthApply.apply(build, HeroGrowth.points(GameSettings.hero_cleared, player.hero.id))  # 판 밖 성장 (깬 전장마다)
	if seal_choice and seal_choice.cards:
		seal_choice.cards.build = build  # 패에 "지금 → 고른 뒤" 값


## 렌더 프레임 기준 성능 기록 (플레이 중에만).
func _process(delta: float) -> void:
	RunOffers.poll_beat(self)  # 장면 끝 박자 뒤 패 (판 시계)
	if waiting_pick:
		return
	if state.is_playing() and not is_choosing():  # 느린 시간 동안은 프레임 시간이 왜곡돼 제외
		perf.sample(delta, spawner.alive_count() if spawner else 0)


func _physics_process(delta: float) -> void:
	if waiting_pick:
		return
	if not state.is_playing():
		_end_time += delta  # 조작 안내 판에서 쓰러져도 결과 화면이 누름을 받게 (안내가 도는 중이면 예전엔 여기까지 안 와 먹통)
		return
	if tutorial_director and tutorial_director.running():
		tutorial_director.tick(delta)
		return
	if get_tree().paused:  # Main은 멈춤 중에도 돈다: 설정·패 고르기 동안 깬 시간·버틴 시간이 늘지 않게
		return
	state.tick(delta)


## 음악 (RunMusic): 영웅 노래 구간 넘나들기·메뉴 곡·승패 곡. 곡 칸은 장면에서 정한다.
## 입장·공통 이야기·영웅 고르기 곡 (비우면 첫 무대 노래의 전주).
@export var menu_track: AudioStream
## 판이 끝났을 때 한 번 트는 짧은 곡 (모든 무대 공용). 비우면 노래의 후주·전주.
@export var victory_track: AudioStream
@export var defeat_track: AudioStream
const SONG_SECTION := RunMusic.SONG_SECTION
var music := RunMusic.new(self)


func music_cue(kind: StringName) -> void:
	music.cue(kind)


func menu_music() -> void:
	music.menu()


func hero_music(hero: HeroData) -> void:
	music.hero(hero)


func stage_music(kind: StringName) -> AudioStream:
	return music.stage_track(kind)


func _on_ended(result: GameState.Result) -> void:
	music_cue(&"victory" if result == GameState.Result.VICTORY else &"defeat")
	_end_time = 0.0
	RunEnd.record(self, result == GameState.Result.VICTORY)  # 이긴 전장·난이도 단계·경지·시간 기록
	var combo := get_node_or_null("HUD/ComboCounter") as ComboCounter
	if combo:
		combo.stop()  # 연타 글씨가 결과 판 위에 남지 않게
	if seal_choice:
		seal_choice.close()
	var banner := get_node_or_null("HUD/BossBanner") as BossBanner
	if banner:
		banner.dismiss()  # '적장 격파' 띠가 결과 판 위에 남지 않게 (판 끝엔 멈춰 띠 시계가 안 흐름)
	GameTime.reset()
	# adb logcat으로도 확인할 수 있게 남긴다.
	print("[HH perf] %s · %.1fs" % [perf.summary(), state.elapsed])
	if spawner:
		spawner.active = false
	if hud and hud.result_hold:  # 쓰러지는 한 박자 (DeathBeat): 멈춤·결과 판은 release_result에서
		return
	_freeze_result()


## 결과 화면으로 멈춘다: 번짐·확대를 걷고 나무를 멈춘다.
func _freeze_result() -> void:
	ImpactFx.clear_flash(Feedback.instance)  # 멈춘 결과 화면에 걷히던 번짐이 남지 않게
	BigBeatCueView.clear_all(get_tree())  # 필살 답 안내 글도 (당긴 화면은 아래 줄이 되돌린다)
	ZoneHopFx.clear_zoom(Feedback.instance)  # 착지·마무리 줌이 결과 화면에 남지 않게
	HurtVignette.clear_all(get_tree())  # 덜 빠진 가장자리 물듦도
	BossPilsalSky.clear_all(get_tree())  # 필살 먹 하늘도 (멈춤 동안 그대로 두므로 결과 화면에 얼어붙지 않게)
	get_tree().paused = true


## 쓰러지는 한 박자가 끝남 (DeathBeat): 결과 판을 보이고 멈춘다.
func release_result() -> void:
	if hud:
		hud.result_hold = false
		hud.queue_redraw()
	_end_time = 0.0  # 결과 판이 보인 때부터 다시 하기 누름 지연
	_freeze_result()


func _unhandled_input(event: InputEvent) -> void:
	if state.is_playing() or _end_time < restart_delay or (hud and hud.result_hold):
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		RunEnd.press(self, RunEnd.action_at(get_viewport().get_visible_rect().size, (event as InputEventScreenTouch).position, hud))


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## 강화 고르기 흐름은 RunOffers (처치·숨 고르기·대기 열기·고른 패). 상태(major_pending·break_picks)는 여기.
func _on_enemy_killed(e: Enemy) -> void:
	RunOffers.on_enemy_killed(self, e)


## 숨 고르기 (물결 끝·보스 단계): 물결 끝이면 마지막 처치 슬로모션, 그리고 쌓인 강화.
func _on_breather(slowmo: bool) -> void:
	RunOffers.on_breather(self, slowmo)


## 물결을 깨서 회복했다: 쓰러진 적 자리가 아니라 영웅 위에 먹은 것처럼 띄운다 (물약과 같은 연출).
func _on_wave_healed(amount: int) -> void:
	var fx := get_node_or_null("RewardFx") as RewardFx
	if fx and player:
		fx.pickup(player.global_position, BreakableField.POTION_COLOR, "+%d" % amount, "체력 회복")


func _one_pick() -> bool:
	return RunOffers.one_pick(self)


func pick_gain(major: bool) -> int:
	return RunOffers.pick_gain(self, major)


func is_choosing() -> bool:
	return offer_wait or (seal_choice != null and seal_choice.is_open())


## 대기 중인 고르기를 연다: 큰 변형(정예) → 레벨업 순 (RunOffers).
func _offer_next() -> void:
	RunOffers.offer_next(self)


func _on_upgrade_chosen(u: UpgradeDef, major: bool) -> void:
	RunOffers.on_upgrade_chosen(self, u, major)
