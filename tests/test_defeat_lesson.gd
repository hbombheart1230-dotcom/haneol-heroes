extends GdUnitTestSuite
## 지난 판의 가르침 (DefeatLesson): 지면 다음 판 맨 처음에 강화 패, 조작 안내 판은 빼고, 저장에 남음.
## 2026-12-04 사용자 "유저가 고르게 — 안 받고 깨고 싶을 수도, 계속 죽으면 몇 장까지": 연패 수만큼 (1·2·3장, 상한),
## 이기면 0, 영웅·전장·난이도마다 따로, '받지 않고 시작' 단추로 건너뜀 (안 받고 이기면 기록만).
## 진짜 main.tscn에서 첫 물결 전에 패 화면이 뜬다. 다시 하기로 시작한 판은 이어서 RunConfig.replay_picks장 더 (한 화면씩).

const TABLE := PackedInt32Array([1, 2, 3])
const YI_K := "yi_sun_sin|hansan_1592|0"


func before_test() -> void:
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()


func after_test() -> void:
	get_tree().paused = false
	GameTime.reset()
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()
	GameSettings.replay_start = false
	GameSettings.hero_clears = {}
	GameSettings.save_settings(GameSettings.test_path())  # 파일에 남은 진 표시가 다음 시험 main.tscn에 읽히지 않게
	GameSettings.hero_stages = {}


func test_streak_grows_to_the_cap_and_win_resets() -> void:
	var k := DefeatLesson.key(&"yi_sun_sin", &"hansan_1592", 0)
	assert_str(k).is_equal(YI_K)
	assert_int(DefeatLesson.cards(k, false, TABLE)).is_equal(0)
	for n in [1, 2, 3, 3, 3]:  # 1패 1장, 2연패 2장, 3연패 이상 3장
		DefeatLesson.record(k, false, false)
		assert_int(DefeatLesson.cards(k, false, TABLE)).override_failure_message("연패 %d" % DefeatLesson.streak(k)).is_equal(n)
	assert_int(DefeatLesson.streak(k)).is_equal(5)
	assert_int(DefeatLesson.cards(k, false, TABLE)).is_equal(3)  # 받아도 줄지 않음 (다음 판에도 같은 수)
	DefeatLesson.record(k, true, false)
	assert_int(DefeatLesson.streak(k)).is_equal(0)
	assert_int(DefeatLesson.cards(k, false, TABLE)).is_equal(0)
	assert_array(Array(GameSettings.lesson_heroes)).is_empty()


func test_counted_per_hero_stage_and_difficulty() -> void:
	var a := DefeatLesson.key(&"sejong", &"gyeongbokgung_1433", 0)
	DefeatLesson.record(a, false, false)
	DefeatLesson.record(a, false, false)
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"sejong", &"gyeongbokgung_1433", 1), false, TABLE)).is_equal(0)  # 어려움은 따로
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"sejong", &"chochungdo", 0), false, TABLE)).is_equal(0)  # 다른 전장
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"yi_sun_sin", &"gyeongbokgung_1433", 0), false, TABLE)).is_equal(0)  # 다른 영웅
	assert_int(DefeatLesson.cards(a, false, TABLE)).is_equal(2)


func test_tutorial_run_neither_counts_nor_gives() -> void:
	DefeatLesson.record(YI_K, false, true)
	assert_int(DefeatLesson.streak(YI_K)).is_equal(0)
	DefeatLesson.record(YI_K, false, false)
	assert_int(DefeatLesson.cards(YI_K, true, TABLE)).is_equal(0)
	assert_int(DefeatLesson.cards(YI_K, false, TABLE)).is_equal(1)  # 안내 판 다음 판에 받는다


func test_old_save_line_counts_as_one_loss_then_moves_to_the_key() -> void:
	GameSettings.lesson_heroes = PackedStringArray(["yi_sun_sin"])  # 예전 저장: 영웅 id만
	assert_int(DefeatLesson.cards(YI_K, false, TABLE)).is_equal(1)
	DefeatLesson.record(YI_K, false, false)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal([YI_K + "=2"])


func test_winning_after_skipping_is_recorded_only() -> void:
	DefeatLesson.record(YI_K, false, false)
	DefeatLesson.record(YI_K, true, false, true)
	assert_array(Array(GameSettings.lesson_skip_wins)).is_equal([YI_K])
	DefeatLesson.record(YI_K, true, false, true)  # 연패 없이 이긴 건 기록하지 않음
	assert_array(Array(GameSettings.lesson_skip_wins)).is_equal([YI_K])


func test_saved_and_old_save_is_empty() -> void:
	var path := "user://test_defeat_lesson_%d.cfg" % OS.get_process_id()
	var old := ConfigFile.new()
	old.set_value("game", "hero_id", "yi_sun_sin")  # 예전 저장: lesson_* 없음
	old.save(path)
	GameSettings.lesson_heroes = PackedStringArray(["x"])
	GameSettings.load_settings(path)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal(["x"])  # 없으면 지금 값 그대로 (처음 켜면 빈 목록)
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=2"])
	GameSettings.lesson_skip_wins = PackedStringArray(["sejong|chochungdo|1"])
	GameSettings.save_settings(path)
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()
	GameSettings.load_settings(path)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal([YI_K + "=2"])
	assert_array(Array(GameSettings.lesson_skip_wins)).is_equal(["sejong|chochungdo|1"])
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


func _stacked(main: Node) -> int:
	var total := 0
	for k in main.progress.stacks:
		total += int(main.progress.stacks[k])
	return total


func test_run_after_loss_opens_lesson_card_with_skip_button() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=1"])
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(main.lesson_key).is_equal(YI_K)
	assert_bool(main.is_choosing()).is_true()
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	assert_str(main.seal_choice.cards.skip_label).is_equal(DefeatLesson.SKIP_LABEL)
	assert_int(main.state.kills).is_equal(0)  # 첫 물결 전
	var u: UpgradeDef = main.seal_choice.choices[0]
	main.seal_choice.pick(0)
	assert_int(int(main.progress.stacks.get(u.id, 0))).is_equal(1)
	assert_bool(main.is_choosing()).is_false()  # 1패 = 한 장
	assert_str(main.seal_choice.cards.skip_label).is_equal("")
	assert_int(DefeatLesson.streak(YI_K)).is_equal(1)  # 받아도 연패 수는 그대로 (이기면 0)


func test_three_losses_give_three_screens_each_skippable() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=4"])  # 상한 3
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	for i in 3:
		assert_bool(main.is_choosing()).override_failure_message("화면 %d" % i).is_true()
		assert_str(main.seal_choice.cards.skip_label).is_equal(DefeatLesson.SKIP_LABEL)
		main.seal_choice.pick(0)
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	assert_int(_stacked(main)).is_equal(3)


func test_skip_starts_right_away_without_cards() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=2"])
	GameSettings.replay_start = true  # 다시 하기 덤까지 모두 건너뜀
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_true()
	main.seal_choice.cards.skip_pressed.emit()
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(main.lesson_skipped).is_true()
	assert_int(_stacked(main)).is_equal(0)
	assert_int(main.progress.pending).is_equal(0)
	assert_int(main.break_picks).is_equal(0)


func test_skip_button_press_and_release_on_it() -> void:
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	add_child(c)
	c.size = Vector2(720, 1280)
	var u := UpgradeDef.new()
	u.title = "시험"
	var one: Array[UpgradeDef] = [u]
	c.open(one, false, {})
	c.skip_label = DefeatLesson.SKIP_LABEL
	c.step(1.0)
	var hits := [0]
	c.skip_pressed.connect(func() -> void: hits[0] += 1)
	var r := c.skip_rect()
	assert_float(r.position.x).is_greater(360.0)  # 오른쪽 아래 (한 손 엄지 자리)
	assert_float(r.position.y).is_greater(900.0)
	c.handle_touch(0, r.get_center(), true)
	c.handle_touch(0, r.get_center(), false)
	assert_int(hits[0]).is_equal(1)
	c.skip_label = ""
	c.handle_touch(0, r.get_center(), true)
	c.handle_touch(0, r.get_center(), false)
	assert_int(hits[0]).is_equal(1)  # 단추가 없으면 그 자리는 그냥 빈 곳


func test_run_without_loss_has_no_card() -> void:
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()


func test_dying_counts_a_loss() -> void:
	var main := _main()
	await get_tree().process_frame
	main.player.health.kill()
	await get_tree().process_frame
	assert_int(DefeatLesson.streak(YI_K)).is_equal(1)


## 다시 하기로 시작한 판 (사용자 2026-12-03 "맨 처음부터 고르게 하자"): 가르침 패 뒤 같은 자리에서 replay_picks장을 한 화면씩.
func test_replay_after_loss_offers_lesson_then_replay_cards_in_turn() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=1"])
	GameSettings.replay_start = true
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	var n: int = main.run_config.replay_picks
	assert_int(n).is_greater_equal(1)
	assert_bool(GameSettings.replay_start).is_false()  # 한 번만 (다음 판에 남지 않게)
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	for i in n + 1:
		assert_bool(main.is_choosing()).override_failure_message("화면 %d" % i).is_true()
		assert_int(main.state.kills).is_equal(0)  # 모두 첫 물결 전
		main.seal_choice.pick(0)
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	assert_int(_stacked(main)).is_equal(n + 1)  # 한 장에 한 단계씩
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
