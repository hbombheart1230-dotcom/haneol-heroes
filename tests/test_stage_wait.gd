extends GdUnitTestSuite
## 전장을 뒤에서 읽는 동안 (29판 검토): 톱니·뒤로 가기·목록이 먹지 않고, 다 읽히면 멈춤 없이 판이 열린다.
## 뒤 읽기가 실패하면 그 자리에서 한 번 더 읽고, 그것도 안 되면 전장 목록으로 돌아간다 (빈 전장으로 판을 열지 않는다).

const MAIN := "res://scenes/main.tscn"
const State := preload("res://tools/ui/menu_state.gd")
const NOWHERE := "res://data/stages/no_such_stage.tres"
const KEEP := ["opening_seen", "title_seen", "intro_seen", "coach_seen", "hero_picked", "stage_picked", "stage_id", "want_stage_list",
	"tutorial_enabled", "story_enabled", "replay_start"]

var _kept := {}


func before_test() -> void:
	State.begin()
	for k in KEEP:
		_kept[k] = _settings().get(k)
	for k in ["opening_seen", "title_seen", "intro_seen", "coach_seen", "hero_picked"]:
		_settings().set(k, true)
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.stage_picked = false
	GameSettings.replay_start = false
	GameSettings.want_stage_list = true
	State.clear_slots("yi_sun_sin", 2, 0, false)
	GameSettings.save_settings()
	StageShelf._asked.clear()
	StageShelf._held = null


func after_test() -> void:
	get_tree().paused = false
	FoeHunt.stop()
	StageShelf._asked.clear()
	StageShelf._held = null
	State.end()
	for k in KEEP:
		_settings().set(k, _kept[k])
	GameTime.reset()


func _settings() -> Script:
	return load("res://scripts/game/game_settings.gd")


## bad = 전장 자료를 못 읽는 칸들 (빈 목록이면 모두 멀쩡). 판 장면은 시험이 끝나면 치운다.
func _main(bad: Array = []) -> Node:
	var m: Node = auto_free((load(MAIN) as PackedScene).instantiate())
	var list: Array[StageTheme] = []
	for c: StageCard in m.stages:
		var d := c
		if bad.has(c.id):
			d = c.duplicate() as StageCard
			d.full_path = NOWHERE
		list.append(d)
	m.stages = list
	add_child(m)
	await get_tree().process_frame
	return m


func _card(m: Node, id: StringName) -> StageCard:
	return RunPick.card_by_id(m, id) as StageCard


## 폰에서처럼 뒤에서 읽기 시작 (headless에서는 StageShelf.request가 하지 않는다).
func _read_behind(m: Node, id: StringName) -> void:
	var path := _card(m, id).full_path
	assert_int(ResourceLoader.load_threaded_request(path)).is_equal(OK)
	StageShelf._asked[path] = true


func _until_run(m: Node) -> void:
	for i in 3000:
		if not m.waiting_pick:
			return
		await get_tree().process_frame


func _tap(m: Node, pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = pos
		e.pressed = down
		m.get_viewport().push_input(e, true)


func _assert_running(m: Node, id: StringName) -> void:
	assert_bool(m.waiting_pick).is_false()
	assert_str(String(m.run_config.stage.id)).is_equal(String(id))
	assert_bool(m.run_config.stage is StageCard).is_false()
	assert_bool(m.stage_select.visible).is_false()
	assert_bool(get_tree().paused).override_failure_message("판이 열렸는데 멈춰 있음").is_false()


func test_nothing_opens_while_the_stage_is_read() -> void:
	var m := await _main()
	assert_bool(m.stage_select.is_open()).is_true()
	_read_behind(m, &"hansan_1592")
	m.stage_select.press(0)
	assert_bool(m.waiting_pick).override_failure_message("기다리는 틈이 없었음").is_true()
	assert_bool(m.stage_select.visible).is_true()
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool(m.settings.is_open()).override_failure_message("뒤로 가기가 설정을 엶").is_false()
	m.settings.close()
	var gear: SettingsButton = m.get_node("HUD/SettingsButton")
	_tap(m, gear.center())
	assert_bool(m.settings.is_open()).override_failure_message("톱니가 설정을 엶").is_false()
	_tap(m, m.stage_select.card_rect(1).get_center())
	assert_str(String(GameSettings.stage_id)).is_equal("hansan_1592")
	await _until_run(m)
	m.settings.close()  # 읽는 동안 열렸던 설정을 닫으면 판이 멈춘 채로 남던 것
	_assert_running(m, &"hansan_1592")
	_tap(m, gear.center())  # 판이 열리면 톱니가 다시 듣는다
	assert_bool(m.settings.is_open()).is_true()
	m.settings.close()
	assert_bool(get_tree().paused).is_false()


## 읽는 동안 앱을 내렸다 올려도 그대로 이어진다.
func test_leaving_the_app_while_reading() -> void:
	var m := await _main()
	_read_behind(m, &"hansan_1592")
	m.stage_select.press(0)
	m.notification(NOTIFICATION_APPLICATION_PAUSED)
	await get_tree().process_frame
	m.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_bool(m.settings.is_open()).is_false()
	await _until_run(m)
	_assert_running(m, &"hansan_1592")


## 뒤 읽기가 실패 (받을 것이 없음): 그 자리에서 다시 읽는다.
func test_failed_reading_is_read_again() -> void:
	var m := await _main()
	var c := _card(m, &"hansan_1592")
	StageShelf._held = null
	StageShelf._asked[c.full_path] = true  # 부탁한 적 없는 경로: load_threaded_get이 null
	assert_object(StageShelf.full(c)).is_not_null()
	StageShelf._held = null
	StageShelf._asked[c.full_path] = true
	m.stage_select.press(0)
	await _until_run(m)
	_assert_running(m, &"hansan_1592")


## 원정 (다른 영웅의 전장)도 같은 길.
func test_expedition_reads_again_too() -> void:
	var m := await _main()
	var id := &"manchuria_395"
	GameSettings.stage_picked = false
	StageShelf._asked[_card(m, id).full_path] = true
	m.stage_select.hide()
	m.stage_select.stage_picked.emit(id)
	await _until_run(m)
	_assert_running(m, id)


## 끝내 못 읽으면 전장 목록으로, 까닭 한 줄과 함께. 거기서 다른 전장은 열린다.
func test_unreadable_stage_goes_back_to_the_list() -> void:
	var m := await _main([&"hansan_1592"])
	_read_behind(m, &"hansan_1592")
	m.stage_select.press(0)
	for i in 600:
		if m.stage_select.notice != "":
			break
		await get_tree().process_frame
	_assert_list(m)
	assert_str(m.stage_select.notice).is_not_empty()
	m.stage_select.press(1)
	await _until_run(m)
	_assert_running(m, &"myeongnyang_1597")


## 다시 하기·장면을 새로 연 판도.
func test_replay_of_an_unreadable_stage_goes_back_to_the_list() -> void:
	GameSettings.want_stage_list = false
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.save_settings()
	_assert_list(await _main([&"hansan_1592"]))


## 적장 사냥 칸도: 사냥을 끝내고 목록으로.
func test_hunt_on_an_unreadable_stage_goes_back_to_the_list() -> void:
	var probe: Node = auto_free((load(MAIN) as PackedScene).instantiate())
	var ids: Array = probe.stages.map(func(st: StageTheme) -> StringName: return st.id)
	assert_bool(FoeHunt.setup(State.hero("yi_sun_sin"), probe.heroes, ids, 7)).is_true()
	SideMode.active = SideMode.HUNT
	GameSettings.save_settings()
	_assert_list(await _main(ids))
	assert_bool(FoeHunt.on()).is_false()
	assert_str(String(SideMode.active)).is_empty()
	assert_dict(SideRecords.best(SideMode.HUNT, &"yi_sun_sin", 0)).is_empty()  # 첫 칸: 이긴 칸이 없다


## 사냥 도중 다음 칸을 못 읽어도 그때까지 이긴 칸은 기록에 남고 (저장까지), 더 좋은 옛 기록은 덮지 않는다.
func test_hunt_keeps_the_rungs_already_won() -> void:
	var probe: Node = auto_free((load(MAIN) as PackedScene).instantiate())
	var ids: Array = probe.stages.map(func(st: StageTheme) -> StringName: return st.id)
	for won in [4, 2]:
		assert_bool(FoeHunt.setup(State.hero("yi_sun_sin"), probe.heroes, ids, 7)).is_true()
		SideMode.active = SideMode.HUNT
		FoeHunt.stage_index = won - 1
		FoeHunt.advance({"elapsed": 100.0 + won})  # 못 읽는 칸이라 나머지는 입힐 일이 없다
		GameSettings.save_settings()
		var m := await _main(ids)
		_assert_list(m)
		m.queue_free()
		await get_tree().process_frame
		var best := SideRecords.best(SideMode.HUNT, &"yi_sun_sin", 0)
		assert_int(int(best.get("n", 0))).is_equal(4)
		assert_float(float(best.get("t", 0.0))).is_equal_approx(104.0, 0.01)
	GameSettings.run_records = {}
	GameSettings.load_settings()
	assert_int(int(SideRecords.best(SideMode.HUNT, &"yi_sun_sin", 0).get("n", 0))).is_equal(4)


func _assert_list(m: Node) -> void:
	assert_bool(m.waiting_pick).override_failure_message("빈 전장으로 판이 열림").is_true()
	assert_bool(m.stage_select.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_bool(GameSettings.want_stage_list).is_true()
	assert_bool(GameSettings.stage_picked).is_false()
