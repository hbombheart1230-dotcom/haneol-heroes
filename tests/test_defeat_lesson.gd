extends GdUnitTestSuite
## 지난 판의 가르침 (DefeatLesson, 사용자 결정 2026-12-01): 지면 그 영웅의 다음 판 맨 처음에 강화 패 한 장,
## 쌓이지 않음, 이기면 사라짐, 조작 안내 판에서 진 것도 셈(2026-12-03), 주기는 안내 판 밖에서, 저장에 남음 (예전 저장은 빈 목록).
## 진짜 main.tscn에서 첫 물결 전에 패 화면이 뜬다. 다시 하기로 시작한 판은 이어서 RunConfig.replay_picks장 더 (한 화면씩).


func before_test() -> void:
	GameSettings.lesson_heroes = PackedStringArray()


func after_test() -> void:
	get_tree().paused = false
	GameTime.reset()
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.replay_start = false
	GameSettings.hero_clears = {}
	GameSettings.save_settings(GameSettings.test_path())  # 파일에 남은 진 표시가 다음 시험 main.tscn에 읽히지 않게
	GameSettings.hero_stages = {}


func test_loss_marks_once_and_win_clears() -> void:
	DefeatLesson.record(&"yi_sun_sin", false)
	DefeatLesson.record(&"yi_sun_sin", false)  # 여러 번 져도 한 장
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["yi_sun_sin"])
	DefeatLesson.record(&"yi_sun_sin", true)
	assert_array(Array(GameSettings.lesson_heroes)).is_empty()


func test_take_gives_one_card_then_nothing() -> void:
	DefeatLesson.record(&"sejong", false)
	assert_bool(DefeatLesson.take(&"yi_sun_sin", false)).is_false()  # 다른 영웅은 받지 않는다
	assert_bool(DefeatLesson.take(&"sejong", false)).is_true()
	assert_bool(DefeatLesson.take(&"sejong", false)).is_false()


func test_tutorial_run_loss_counts_but_is_given_outside_the_tutorial() -> void:
	DefeatLesson.record(&"yi_sun_sin", false)  # 조작 안내 판에서 져도 센다 (사용자 2026-12-03 "왜 첫 판에는 안 나와?")
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["yi_sun_sin"])
	assert_bool(DefeatLesson.take(&"yi_sun_sin", true)).is_false()  # 안내가 도는 판에서는 주지 않고
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["yi_sun_sin"])  # 다음 판에 받는다
	assert_bool(DefeatLesson.take(&"yi_sun_sin", false)).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/game/run_end.gd").contains("DefeatLesson.record(hero.id, won)")).is_true()


func test_saved_and_old_save_is_empty() -> void:
	var path := "user://test_defeat_lesson_%d.cfg" % OS.get_process_id()
	var old := ConfigFile.new()
	old.set_value("game", "hero_id", "yi_sun_sin")  # 예전 저장: lesson_heroes 없음
	old.save(path)
	GameSettings.lesson_heroes = PackedStringArray(["x"])
	GameSettings.load_settings(path)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["x"])  # 없으면 지금 값 그대로 (처음 켜면 빈 목록)
	GameSettings.lesson_heroes = PackedStringArray(["gwanggaeto"])
	GameSettings.save_settings(path)
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.load_settings(path)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["gwanggaeto"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _main() -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	return main


func test_run_after_loss_opens_lesson_card_before_first_wave() -> void:
	GameSettings.lesson_heroes = PackedStringArray(["yi_sun_sin"])
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_true()
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	assert_int(main.state.kills).is_equal(0)  # 첫 물결 전
	assert_array(Array(GameSettings.lesson_heroes)).is_empty()  # 받았으니 지움 (쌓이지 않음)
	var u: UpgradeDef = main.seal_choice.choices[0]
	main.seal_choice.pick(0)
	assert_int(int(main.progress.stacks.get(u.id, 0))).is_equal(1)
	assert_bool(main.is_choosing()).is_false()  # 한 장뿐
	assert_str(main.seal_choice.cards.headline).is_equal("")


func test_run_without_loss_has_no_card() -> void:
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()


func test_dying_marks_the_hero() -> void:
	var main := _main()
	await get_tree().process_frame
	main.player.health.kill()
	await get_tree().process_frame
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["yi_sun_sin"])


## 다시 하기로 시작한 판 (사용자 2026-12-03 "맨 처음부터 고르게 하자"): 가르침 패 뒤 같은 자리에서 replay_picks장을 한 화면씩.
func test_replay_after_loss_offers_lesson_then_replay_cards_in_turn() -> void:
	GameSettings.lesson_heroes = PackedStringArray(["yi_sun_sin"])
	GameSettings.replay_start = true
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	var n: int = main.run_config.replay_picks
	assert_int(n).is_greater_equal(1)
	assert_bool(GameSettings.replay_start).is_false()  # 한 번만 (다음 판에 남지 않게)
	assert_bool(main.is_choosing()).is_true()
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	var picked := 0
	for i in n + 1:
		assert_bool(main.is_choosing()).override_failure_message("화면 %d" % i).is_true()
		assert_int(main.state.kills).is_equal(0)  # 모두 첫 물결 전
		main.seal_choice.pick(0)
		picked += 1
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	var total := 0
	for k in main.progress.stacks:
		total += int(main.progress.stacks[k])
	assert_int(total).is_equal(n + 1)  # 한 장에 한 단계씩
	assert_int(main.progress.pending).is_equal(0)  # 경지 적립은 건드리지 않음


func test_replay_without_loss_offers_only_replay_cards() -> void:
	GameSettings.replay_start = true
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_true()
	assert_str(main.seal_choice.cards.headline).is_equal("")  # 가르침 한 줄은 진 판 뒤에만
	for i in main.run_config.replay_picks:
		main.seal_choice.pick(0)
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()


func test_result_buttons_set_and_clear_replay_start() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/game/run_end.gd")
	assert_bool(src.contains("GameSettings.replay_start = true")).is_true()
	assert_bool(src.contains("GameSettings.replay_start = false")).is_true()
