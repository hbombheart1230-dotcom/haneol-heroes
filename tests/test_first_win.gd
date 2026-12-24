extends GdUnitTestSuite
## 조작 안내로 시작한 첫 판에서 바로 이겨도 칭호·이름 새기기·깬 시간을 받는다 (12-24). 진짜 main.tscn의 판 끝 신호로 본다.

const KEYS := ["title_seen", "opening_seen", "hero_picked", "hero_id", "hero_cleared", "cleared_stages", "hero_clears", "level_cleared",
	"stage_picked", "hero_stages", "want_stage_list", "tutorial_enabled", "tutorial_done", "tutorial_seen_heroes", "coach_seen", "run_records",
	"stage_records", "lesson_heroes", "difficulty_id", "heroes_all_open", "hero_unlock_pending"]

var _saved := {}
var _recording := true


func before_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		_saved[k] = gs.get(k)
	_recording = RunRecords.recording
	RunRecords.recording = true
	GameSettings.settings_path = GameSettings.test_path()


func after_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		gs.set(k, _saved[k])
	RunRecords.recording = _recording
	get_tree().paused = false
	GameTime.reset()
	GameSettings.save_settings()


## 새로 깐 사람의 첫 판 (안내가 막 시작됨).
func _first_run() -> Node:
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.hero_clears = {}
	GameSettings.level_cleared = {}
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = true
	GameSettings.run_records = {}
	GameSettings.stage_records = {}
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.difficulty_id = &"normal"
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	assert_bool(main.tutorial_director.running()).is_true()
	return main


func _carves(main: Node) -> int:
	return main.hud.get_children().filter(func(c: Node) -> bool: return c is InitialsCarve).size()


func test_winning_the_very_first_run_gives_title_name_and_time() -> void:
	var main: Node = await _first_run()
	main.tutorial_director.run.skip()
	for i in 30:  # 안내가 끝난 뒤 싸움 시간이 흐른다
		await get_tree().physics_frame
	var t: float = main.state.elapsed
	assert_float(t).is_greater(0.0)
	main.state.boss_defeated()
	var r: Dictionary = main.hud.run_record
	assert_float(float(r.get("t", 0.0))).is_equal_approx(t, 0.05)  # 안내 시간은 안 든다
	assert_str(String(r.get("title", ""))).is_not_empty()
	assert_bool(bool(r.get("title_new", false))).is_true()
	assert_bool(TitleBook.earned().has("first_win")).is_true()
	assert_int(RunRecords.board(&"hansan_1592", 0).size()).is_equal(1)
	assert_int(int(r.get("x", -1))).is_equal(main.player.hit_log.total)
	assert_int(_carves(main)).is_equal(1)
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_the_practice_partner_leaves_no_hits_on_the_record() -> void:
	var main: Node = await _first_run()
	TutorialDriver.skip_to(main.tutorial_director.run, &"evade")
	for i in 60 * 5:  # 붉은 예고를 피하지 않고 다 맞아 본다
		await get_tree().physics_frame
	assert_int(main.player.hit_log.total).is_equal(0)
	assert_float(main.state.elapsed).is_equal(0.0)
	main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_losing_the_very_first_run_shows_the_next_goal() -> void:
	var main: Node = await _first_run()
	main.tutorial_director.run.skip()
	main.state.player_died()
	assert_str(String(main.hud.run_record.get("goal", ""))).is_not_empty()
	assert_int(RunRecords.board(&"hansan_1592", 0).size()).is_equal(0)
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame
