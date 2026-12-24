extends GdUnitTestSuite
## 지난 판의 가르침 (DefeatLesson): 지면 다음 판 맨 처음에 강화 패, 조작 안내 판은 빼고, 저장에 남음.
## 2026-12-04 사용자 "유저가 고르게 — 안 받고 깨고 싶을 수도, 계속 죽으면 몇 장까지": 연패 수만큼 (1·2·3장, 상한),
## 이기면 0, 영웅·전장·난이도마다 따로, 판 시작 물음('받지 않기'·1~n장, 안 받고 이기면 기록만), 시뮬은 늘 다 받기.
## 진짜 main.tscn에서 첫 물결 전에 패 화면이 뜬다. 다시 하기로 시작한 판은 이어서 RunConfig.replay_picks장 더 (한 화면씩).

var table := PackedInt32Array([1, 2, 3])
const YI_K := "yi_sun_sin|hansan_1592|0"


func before_test() -> void:
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()


func after_test() -> void:
	LessonAsk.auto_take_all = false
	get_tree().paused = false
	GameTime.reset()
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()
	GameSettings.replay_start = false
	GameSettings.hero_clears = {}
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.save_settings(GameSettings.test_path())  # 파일에 남은 진 표시가 다음 시험 main.tscn에 읽히지 않게
	GameSettings.hero_stages = {}


func test_streak_grows_to_the_cap_and_win_resets() -> void:
	var k := DefeatLesson.key(&"yi_sun_sin", &"hansan_1592", 0)
	assert_str(k).is_equal(YI_K)
	assert_int(DefeatLesson.cards(k, false, table)).is_equal(0)
	for n in [1, 2, 3, 3, 3]:  # 1패 1장, 2연패 2장, 3연패 이상 3장
		DefeatLesson.record(k, false, false)
		assert_int(DefeatLesson.cards(k, false, table)).override_failure_message("연패 %d" % DefeatLesson.streak(k)).is_equal(n)
	assert_int(DefeatLesson.streak(k)).is_equal(5)
	assert_int(DefeatLesson.cards(k, false, table)).is_equal(3)  # 받아도 줄지 않음 (다음 판에도 같은 수)
	DefeatLesson.record(k, true, false)
	assert_int(DefeatLesson.streak(k)).is_equal(0)
	assert_int(DefeatLesson.cards(k, false, table)).is_equal(0)
	assert_array(Array(GameSettings.lesson_heroes)).is_empty()


func test_counted_per_hero_stage_and_difficulty() -> void:
	var a := DefeatLesson.key(&"sejong", &"gyeongbokgung_1433", 0)
	DefeatLesson.record(a, false, false)
	DefeatLesson.record(a, false, false)
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"sejong", &"gyeongbokgung_1433", 1), false, table)).is_equal(0)  # 어려움은 따로
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"sejong", &"chochungdo", 0), false, table)).is_equal(0)  # 다른 전장
	assert_int(DefeatLesson.cards(DefeatLesson.key(&"yi_sun_sin", &"gyeongbokgung_1433", 0), false, table)).is_equal(0)  # 다른 영웅
	assert_int(DefeatLesson.cards(a, false, table)).is_equal(2)


func test_tutorial_run_neither_counts_nor_gives() -> void:
	DefeatLesson.record(YI_K, false, true)
	assert_int(DefeatLesson.streak(YI_K)).is_equal(0)
	DefeatLesson.record(YI_K, false, false)
	assert_int(DefeatLesson.cards(YI_K, true, table)).is_equal(0)
	assert_int(DefeatLesson.cards(YI_K, false, table)).is_equal(1)  # 안내 판 다음 판에 받는다


## 예전 저장 줄은 다음 판에 1장만 주고 연패로 잇지 않는다 (사용자 15판 "2번 죽었는데 3장").
func test_old_save_line_gives_one_card_but_does_not_add_to_the_streak() -> void:
	GameSettings.lesson_heroes = PackedStringArray(["yi_sun_sin"])  # 예전 저장: 영웅 id만
	assert_int(DefeatLesson.cards(YI_K, false, table)).is_equal(1)
	DefeatLesson.record(YI_K, false, false)
	assert_array(Array(GameSettings.lesson_heroes)).is_equal([YI_K + "=1"])
	DefeatLesson.record(YI_K, false, false)
	assert_int(DefeatLesson.cards(YI_K, false, table)).is_equal(2)  # 2번 죽으면 2장


func test_winning_after_skipping_is_recorded_only() -> void:
	DefeatLesson.record(YI_K, false, false)
	DefeatLesson.record(YI_K, true, false, true)
	assert_array(Array(GameSettings.lesson_skip_wins)).is_equal([YI_K])
	DefeatLesson.record(YI_K, true, false, true)  # 연패 없이 이긴 건 기록하지 않음
	assert_array(Array(GameSettings.lesson_skip_wins)).is_equal([YI_K])


func test_saved_and_old_save_is_empty() -> void:
	var path := "user://test_defeat_lesson_%d.cfg" % OS.get_process_id()
	var old := ConfigFile.new()
	old.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	old.set_value("game", "hero_clears", {})
	old.set_value("game", "stage_records", {})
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
	GameSettings.hero_cleared = {}  # 앞 시험이 남긴 깬 전장이면 2장(명량)부터 시작한다
	GameSettings.cleared_stages = PackedStringArray()  # 옛 저장 꼴 기록도 불러올 때 영웅 기록으로 옮겨진다 (CampaignProgress.migrate)
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	return main


func _stacked(main: Node) -> int:
	var total := 0
	for k in main.progress.stacks:
		total += int(main.progress.stacks[k])
	return total


func test_run_after_loss_asks_first_then_opens_the_chosen_cards() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=1"])
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(main.lesson_key).is_equal(YI_K)
	assert_object(main.lesson_ask).is_not_null()
	assert_bool(main.lesson_ask.is_open()).is_true()  # 먼저 묻는다
	assert_int(main.lesson_ask.max_n).is_equal(1)
	assert_bool(main.is_choosing()).is_false()
	assert_bool(get_tree().paused).is_true()
	main.lesson_ask.choose(1)
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_true()
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	assert_int(main.state.kills).is_equal(0)  # 첫 물결 전
	var u: UpgradeDef = main.seal_choice.choices[0]
	main.seal_choice.pick(0)
	assert_int(int(main.progress.stacks.get(u.id, 0))).is_equal(1)
	assert_bool(main.is_choosing()).is_false()  # 고른 한 장
	assert_bool(main.lesson_skipped).is_false()
	assert_int(DefeatLesson.streak(YI_K)).is_equal(1)  # 받아도 연패 수는 그대로 (이기면 0)


func test_three_losses_can_take_two_of_three() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=4"])  # 상한 3
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(main.lesson_ask.max_n).is_equal(3)
	main.lesson_ask.choose(2)
	await get_tree().process_frame
	for i in 2:
		assert_bool(main.is_choosing()).override_failure_message("화면 %d" % i).is_true()
		main.seal_choice.pick(0)
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	assert_int(_stacked(main)).is_equal(2)


func test_no_thanks_starts_right_away() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=2"])
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	main.lesson_ask.choose(0)
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(main.lesson_skipped).is_true()
	assert_int(_stacked(main)).is_equal(0)
	assert_int(main.progress.pending).is_equal(0)
	assert_int(main.break_picks).is_equal(0)


func test_ask_buttons_sit_bottom_right_and_only_up_to_max() -> void:
	var a: LessonAsk = auto_free(LessonAsk.new())
	add_child(a)
	a.size = Vector2(720, 1280)
	var got := [-1]
	a.answered.connect(func(k: int) -> void: got[0] = k)
	a.open(2)
	a.step(1.0)
	assert_str(a.label_of(0)).is_equal(DefeatLesson.NO_LABEL)
	assert_str(a.label_of(2)).is_equal("2장")
	for i in 3:
		var r := a.button_rect(i)
		assert_float(r.position.x).is_greater(360.0)  # 오른쪽 (한 손 엄지 자리)
		assert_float(r.position.y).is_greater(640.0)  # 아래 절반
	assert_float(a.button_rect(2).position.y).is_greater(a.button_rect(0).position.y)  # 세로로, 많이 받기가 맨 아래
	assert_int(a.button_at(a.button_rect(2).get_center() - Vector2(0, 3.0 * 200.0))).is_equal(-1)  # 3장 자리엔 단추 없음
	var c := a.button_rect(1).get_center()
	a.handle_touch(0, c, true)
	a.handle_touch(0, c, false)
	assert_int(got[0]).is_equal(1)
	assert_bool(a.is_open()).is_false()
	get_tree().paused = false


func test_bots_always_take_all() -> void:
	LessonAsk.auto_take_all = true
	var a: LessonAsk = auto_free(LessonAsk.new())
	add_child(a)
	var got := [-1]
	a.answered.connect(func(k: int) -> void: got[0] = k)
	a.open(3)
	await get_tree().process_frame
	LessonAsk.auto_take_all = false
	assert_int(got[0]).is_equal(3)
	assert_bool(a.is_open()).is_false()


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


## 다시 하기로 시작한 진 판 (사용자 15판 신고 "다시하기 패가 2번 죽었는데 3장"): 물음에서 고른 수 = 받는 장 수, 덤은 안 붙는다.
func test_replay_after_two_losses_gives_exactly_the_chosen_count() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=2"])
	GameSettings.replay_start = true
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(GameSettings.replay_start).is_false()  # 한 번만 (다음 판에 남지 않게)
	assert_int(DefeatLesson.cards(YI_K, false, main.run_config.lesson_cards)).is_equal(2)  # 단추 최대 2장
	main.lesson_ask.choose(2)
	await get_tree().process_frame
	assert_str(main.seal_choice.cards.headline).is_equal(DefeatLesson.HEADLINE)
	for i in 2:
		assert_bool(main.is_choosing()).override_failure_message("화면 %d" % i).is_true()
		assert_int(main.state.kills).is_equal(0)  # 모두 첫 물결 전
		main.seal_choice.pick(0)
		await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()  # 정확히 2번
	assert_int(_stacked(main)).is_equal(2)
	assert_int(main.progress.pending).is_equal(0)  # 경지 적립은 건드리지 않음


## 다시 하기로 시작한 진 판에서 '받지 않기': 덤도 없다.
func test_replay_after_loss_skip_gives_nothing() -> void:
	GameSettings.lesson_heroes = PackedStringArray([YI_K + "=1"])
	GameSettings.replay_start = true
	var main := _main()
	await get_tree().process_frame
	await get_tree().process_frame
	main.lesson_ask.choose(0)
	await get_tree().process_frame
	assert_bool(main.is_choosing()).is_false()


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


## 안내가 끝난 뒤 진 첫 판은 진 판으로 센다 (사용자 12-24: 죽고 다시 시작해도 패 물음이 안 뜸). 안내 도중이면 그대로 안 센다.
func test_death_after_the_guide_finished_counts_as_a_loss() -> void:
	assert_bool(RunEnd.guiding(null)).is_false()
	var d := TutorialDirector.new(null)
	assert_bool(RunEnd.guiding(d)).is_false()  # 시작 전
	var data := TutorialData.new()
	d.run = TutorialProgress.new(data)
	assert_bool(RunEnd.guiding(d)).is_false()  # 단계 없음 = 끝남
	data.steps.append(TutorialStep.new())
	assert_bool(RunEnd.guiding(d)).is_true()  # 안내 도중
	DefeatLesson.record(YI_K, false, RunEnd.guiding(null))
	assert_int(DefeatLesson.streak(YI_K)).is_equal(1)
