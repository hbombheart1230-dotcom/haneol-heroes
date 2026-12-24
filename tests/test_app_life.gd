extends GdUnitTestSuite
## 앱의 삶과 기록 (출시 전 훑기 12-24): 멈춘 동안 깬 시간·버틴 시간이 늘지 않는다 · 끝없는 싸움·적장 사냥을 도중에 나가거나
## 앱이 뒤로 갔다가 꺼져도 그때까지의 기록은 남는다 · 전화·홈으로 뒤로 가면 싸움이 멈춘 채 기다린다.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.run_records, RunRecords.recording, GameSettings.tutorial_done, GameSettings.lesson_heroes,
		GameSettings.hero_cleared, GameSettings.cleared_stages, GameSettings.hero_clears, GameSettings.stage_id]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.run_records = {}
	RunRecords.recording = true
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()
	SideMode.stop()


func after_test() -> void:
	SideMode.stop()
	get_tree().paused = false
	GameTime.reset()
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.run_records = _old[1]
	RunRecords.recording = _old[2]
	GameSettings.tutorial_done = _old[3]
	GameSettings.lesson_heroes = _old[4]
	GameSettings.hero_cleared = _old[5]
	GameSettings.cleared_stages = _old[6]
	GameSettings.hero_clears = _old[7]
	GameSettings.stage_id = _old[8]
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = false


func _main() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	await get_tree().process_frame
	assert_bool(main.waiting_pick).is_false()
	return main


func _endless() -> Node:
	assert_bool(SideMode.start(SideMode.ENDLESS, load("res://data/heroes/yi_sun_sin.tres"))).is_true()
	GameSettings.save_settings()  # 전장 고르기가 하듯 (장면이 저장을 다시 읽는다)
	var main: Node = await _main()
	assert_that(SideMode.of(main)).is_equal(SideMode.ENDLESS)
	return main


## 앱이 꺼졌다 켜진 것처럼 파일에서 다시 읽은 끝없는 싸움 기록.
func _saved_best() -> Dictionary:
	GameSettings.run_records = {}
	GameSettings.load_settings()
	return SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin")


func test_time_does_not_run_while_settings_are_open() -> void:
	var main: Node = await _main()
	main.settings.open()
	assert_bool(get_tree().paused).is_true()
	var t: float = main.state.elapsed
	for i in 10:
		await get_tree().physics_frame
	assert_float(main.state.elapsed).is_equal(t)
	main.settings.close()
	for i in 3:
		await get_tree().physics_frame
	assert_float(main.state.elapsed).is_greater(t)


func test_leaving_endless_keeps_the_record() -> void:
	var main: Node = await _endless()
	main.state.elapsed = 600.0
	main.flow.prepare_exit()  # 설정 "전장 나가기"가 맨 먼저 부른다 (exit은 장면까지 새로 연다)
	GameSettings.back_to_stage_list()
	assert_float(float(_saved_best().get("t", 0.0))).is_equal_approx(600.0, 0.5)


func test_app_killed_in_background_keeps_the_record() -> void:
	var main: Node = await _endless()
	main.state.elapsed = 600.0
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_float(float(_saved_best().get("t", 0.0))).is_equal_approx(600.0, 0.5)


## 뒤로 갔다 돌아와 쓰러지면 결과는 뒤로 가기 전과 같게: 새 기록이고, '그 전 기록'은 이 판 전의 것.
func test_result_after_coming_back_is_as_if_never_left() -> void:
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), &"yi_sun_sin", {"t": 100.0, "k": 5, "r": 1})
	var main: Node = await _endless()
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), &"yi_sun_sin", {"t": 100.0, "k": 5, "r": 1})
	main.state.elapsed = 600.0
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	var out := SideMode.finish(main, {"t": 600.0, "k": 0, "r": 1})
	assert_bool(bool(out["new"])).is_true()
	assert_float(float(out["before"].get("t", 0.0))).is_equal(100.0)
	assert_float(float(_saved_best()["t"])).is_equal(600.0)


## 더 좋은 옛 기록은 도중 기록이 덮지 않는다.
func test_worse_run_does_not_replace_the_best() -> void:
	var main: Node = await _endless()
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), &"yi_sun_sin", {"t": 900.0, "k": 50, "r": 3})
	GameSettings.save_settings()
	main.state.elapsed = 600.0
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_float(float(_saved_best()["t"])).is_equal(900.0)


## 전화·홈: 돌아오면 설정 화면이 떠 있고 싸움은 멈춰 있다. 이미 멈춘 화면 위에는 겹쳐 열지 않는다.
func test_going_to_background_pauses_the_fight() -> void:
	var main: Node = await _main()
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(main.settings.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	main.settings.close()
	assert_bool(get_tree().paused).is_false()
	get_tree().paused = true  # 다른 화면이 멈춰 둔 동안
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(main.settings.is_open()).is_false()


## 보통 전장은 도중에 나가도 기록하지 않는다 (이긴 판만).
func test_normal_stage_leaves_no_side_record() -> void:
	var main: Node = await _main()
	main.state.elapsed = 600.0
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_dict(_saved_best()).is_empty()
