extends GdUnitTestSuite
## 출시 검토에서 고친 것 (12-25): 이김은 대장이 쓰러진 순간 저장 (WinHold) · 구매 연결이 매달리면 풀림 (ConnectWatch) ·
## 설정의 개인정보처리방침 단추 (SettingsFoot) · 초점을 잃으면 멈춤 (FocusWatch).

const KEYS := ["title_seen", "opening_seen", "hero_picked", "hero_id", "stage_picked", "hero_stages", "want_stage_list", "tutorial_done",
	"difficulty_id", "full_unlocked", "sfx_volume", "settings_path"]
const STAGE := "hansan_1592"

var _saved := {}
var _recording := true


func before_test() -> void:
	var gs: Script = GameSettings
	for k: String in KEYS + WinHold.KEYS.map(func(n: StringName) -> String: return String(n)):
		var v: Variant = gs.get(k)
		_saved[k] = v.duplicate(true) if v is Dictionary else v
	_recording = RunRecords.recording
	RunRecords.recording = true
	SideMode.stop()
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()


func after_test() -> void:
	var gs: Script = GameSettings
	get_tree().paused = false
	GameTime.reset()
	GameSettings.remove_save_files()
	for k: String in _saved:
		gs.set(k, _saved[k])
	RunRecords.recording = _recording
	FullUnlock.rules_override = null
	HeroUnlock.rules_override = null
	SettingsFoot.opener = OS.shell_open


## 새 저장으로 한산도 판을 연다.
func _open_main() -> Node:
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.want_stage_list = false
	GameSettings.tutorial_done = true
	GameSettings.difficulty_id = &"normal"
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.hero_clears = {}
	GameSettings.level_cleared = {}
	GameSettings.stage_records = {}
	GameSettings.run_records = {}
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.heroes_all_open = false
	GameSettings.hero_unlock_pending = ""
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	return main


## 대장을 쓰러뜨린다 (처치 연출이 막 시작된 때).
func _boss_down() -> Node:
	var main: Node = await _open_main()
	main.state.elapsed = 90.0
	var boss: Enemy = (main.get_node("EnemySpawner") as EnemySpawner).spawn_boss()
	boss.health.kill()
	await get_tree().physics_frame
	assert_bool(main.state.is_playing()).is_true()  # 연출 중: 아직 결과가 아니다
	return main


## 파일에 적힌 이긴 전장.
func _on_disk() -> PackedStringArray:
	var cfg: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
	return PackedStringArray((cfg.get_value("game", "hero_cleared", {}) as Dictionary).get("yi_sun_sin", PackedStringArray()))


func _drop(main: Node) -> void:
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_win_is_on_disk_the_moment_the_boss_falls() -> void:
	var main: Node = await _boss_down()
	assert_bool(_on_disk().has(STAGE)).is_true()
	main.settings.open()  # 연출 중에 설정을 만지고 전장을 나가도 남는다
	main.settings.set_value(&"sfx", 0.5)
	main.settings.close()
	main.flow.prepare_exit()
	GameSettings.back_to_stage_list()
	await _drop(main)
	GameSettings.hero_cleared = {}
	GameSettings.load_settings()
	assert_bool(PackedStringArray(GameSettings.hero_cleared.get("yi_sun_sin", PackedStringArray())).has(STAGE)).is_true()
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(1)
	assert_int(RunRecords.board(STAGE, 0).size()).is_equal(1)


## 연출이 끝나 판 끝 기록이 와도 한 번만 적히고, 결과 화면은 처음 이긴 판 그대로.
func test_finished_win_is_recorded_once() -> void:
	HeroUnlock.rules_override = LockRig.ordered()  # 새 영웅 줄까지 한 번만 (하나씩 여는 옛 규칙)
	var main: Node = await _boss_down()
	main.state.boss_defeated()
	assert_int(main.state.result).is_equal(GameState.Result.VICTORY)
	assert_bool(WinHold.held(main)).is_false()
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(1)
	assert_int(RunRecords.board(STAGE, 0).size()).is_equal(1)
	assert_bool(main.hud.next_opened).is_true()
	assert_bool(bool(main.hud.run_record.get("title_new", false))).is_true()
	assert_bool(bool(main.hud.run_record.get("nofall", false))).is_true()
	assert_str(main.hud.unlock_line).is_not_empty()
	assert_bool(_on_disk().has(STAGE)).is_true()
	await _drop(main)


## 연출 중에 영웅이 쓰러지면 예전처럼 진 판: 이김은 파일에서도 사라지고 연패가 하나 는다.
func test_hero_falling_with_the_boss_is_still_a_defeat() -> void:
	var main: Node = await _boss_down()
	main.state.player_died()
	assert_int(main.state.result).is_equal(GameState.Result.DEFEAT)
	assert_bool(_on_disk().has(STAGE)).is_false()
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(0)
	assert_int(RunRecords.board(STAGE, 0).size()).is_equal(0)
	assert_int(DefeatLesson.streak(DefeatLesson.key(&"yi_sun_sin", StringName(STAGE), 0))).is_equal(1)
	await _drop(main)


## 영웅이 먼저 쓰러졌으면 뒤이어 쓰러진 대장은 이김이 아니다.
func test_boss_falling_after_the_hero_saves_no_win() -> void:
	var main: Node = await _open_main()
	var boss: Enemy = (main.get_node("EnemySpawner") as EnemySpawner).spawn_boss()
	main.state.player_died()
	boss.health.kill()
	assert_bool(WinHold.held(main)).is_false()
	assert_bool(_on_disk().has(STAGE)).is_false()
	await _drop(main)


## 대장이 쓰러질 때 늦은 회피가 죽는 한 대를 쥐고 있으면 이김을 아직 적지 않는다: 피하면 그때 적고, 못 피하면 진 판 (12-30).
func test_win_waits_for_a_held_fatal_blow() -> void:
	for dodged: bool in [true, false]:
		var t := [100.0]
		LateDodge.clock = func() -> Array: return [t[0], 1.0 / 60.0]
		var main: Node = await _open_main()
		main.state.elapsed = 90.0
		var p := main.player as Player
		p.late.offer = EnemyAttack.new(load("res://data/enemies/chaser.tres").attack, 0.0)
		assert_bool(p.late.begin(p, 99999)).is_true()
		p.late.offer = null
		var boss: Enemy = (main.get_node("EnemySpawner") as EnemySpawner).spawn_boss()
		boss.health.kill()
		assert_bool(WinHold.held(main)).is_false()
		assert_bool(_on_disk().has(STAGE)).is_false()
		if dodged:
			p.late.undo(p)
			assert_bool(WinHold.held(main)).is_true()
			assert_bool(_on_disk().has(STAGE)).is_true()
		else:
			t[0] += 5.0
			p.late.tick(p)
			assert_bool(p.is_dead()).is_true()
			assert_bool(WinHold.held(main)).is_false()
			assert_bool(_on_disk().has(STAGE)).is_false()
		LateDodge.clock = Callable()
		await _drop(main)


## 끝내 답하지 않는 창구.
class SilentBackend extends PurchaseBackend:
	var starts := 0

	func start(_id: String) -> void:
		starts += 1


func test_hanging_connection_ends_and_can_be_tried_again() -> void:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	GameSettings.full_unlocked = false
	var b := SilentBackend.new()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	add_child(panel)
	panel.service = svc
	panel.open("시험")
	var watch := svc.get_node("ConnectWatch") as ConnectWatch
	assert_float(watch.time_left).is_between(1.0, ConnectWatch.LIMIT)
	watch.timeout.emit()
	assert_int(svc.status).is_equal(PurchaseService.Status.UNAVAILABLE)
	assert_str(panel.status_line()).is_equal(PurchaseService.UNREACHED)
	svc._on_retry()  # 저절로 다시 잇는 동안에도 까닭은 남는다
	assert_int(b.starts).is_equal(2)
	assert_int(svc.status).is_equal(PurchaseService.Status.CONNECTING)
	assert_str(panel.status_line()).is_equal(PurchaseService.UNREACHED)
	svc.buy()  # 누르면 눌린 것이 보인다
	assert_str(panel.status_line()).is_not_equal(PurchaseService.UNREACHED)
	watch.timeout.emit()
	svc.buy()  # 끊긴 뒤에는 누를 때마다 다시 잇는다
	assert_int(b.starts).is_equal(3)
	b.connected.emit("₩3,900")  # 뒤늦은 답도 받는다
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	assert_bool(watch.is_stopped()).is_true()


func test_settings_open_the_privacy_page() -> void:
	var opened: Array[String] = []
	SettingsFoot.opener = func(url: String) -> void: opened.append(url)
	var s: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(s)
	for w: float in [600.0, 720.0, 1080.0]:
		s.size = Vector2(w, 1280)
		var r := s.privacy_rect()
		assert_bool(s.panel_rect().encloses(r)).is_true()
		for o: Rect2 in [s.credits_rect(), s.test_rect(), s.share_rect(), s.close_rect(), s.exit_rect()]:
			assert_bool(r.intersects(o)).override_failure_message(str(w)).is_false()
		for english: bool in [false, true]:
			Loc.apply("en" if english else Loc.KO)
			var px := SettingsFoot.label_px(SettingsFoot.PRIVACY, 26, r.size.x - 16.0)
			assert_int(px).is_greater_equal(18)
			assert_str(Loc.t(SettingsFoot.PRIVACY)).is_equal("Privacy Policy" if english else SettingsFoot.PRIVACY)
		Loc.apply(Loc.KO)
	s.open()
	var at := s.privacy_rect().get_center()
	s.handle_touch(0, at, true)
	s.handle_touch(0, at, false)
	assert_array(opened).is_equal(["https://hbombheart1230-dotcom.github.io/haneol-heroes/"])
	assert_bool(s.is_open()).is_true()
	s.close()


## 진짜 판: 초점을 잃으면 한 번만 멈춘다. 있는 동안(화면을 나눠도)은 그대로, 잠깐 비는 것은 넘긴다.
func test_losing_focus_pauses_once() -> void:
	var main: Node = await _open_main()
	assert_object(FocusWatch.attach(main)).is_null()  # 안드로이드만
	var w := FocusWatch.new()
	w.set_process(false)
	w.main = main
	main.add_child(w)
	FocusWatch._seen = false
	_checks(w, [false, false, false])  # 초점을 한 번도 못 본 기기
	assert_bool(main.settings.is_open()).is_false()
	_checks(w, [true, true, false, true])
	assert_bool(main.settings.is_open()).is_false()
	_checks(w, [false, false])
	assert_bool(main.settings.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	main.settings.close()
	_checks(w, [false, false, false])  # 손으로 풀었으면 다시 멈추지 않는다
	assert_bool(main.settings.is_open()).is_false()
	_checks(w, [true])
	get_tree().paused = true  # 다른 멈춤(광폭 등) 중에 잃음: 풀리면 멈춘다
	_checks(w, [false, false, false])
	assert_bool(main.settings.is_open()).is_false()
	get_tree().paused = false
	_checks(w, [false])
	assert_bool(main.settings.is_open()).is_true()
	main.settings.close()
	var next := FocusWatch.new()  # 초점 없는 채 판이 새로 열림 (다시 하기)
	next.set_process(false)
	next.main = main
	main.add_child(next)
	_checks(next, [false, false])
	assert_bool(main.settings.is_open()).is_true()
	main.settings.close()
	FocusWatch._seen = false
	await _drop(main)


func _checks(w: FocusWatch, seen: Array) -> void:
	for has: bool in seen:
		w.on_focus(has)
