extends GdUnitTestSuite
## 난이도 틀 (B1): 보통·어려움·지옥 데이터, 고르기 단추(누를 때마다 순환·저장), 판 시작 때 RunConfig로 넘김.
## 수치를 올리는 칸은 없고(난이도 원칙), 단계 번호만 다른 데이터가 읽는다 (BossDraw.level_of).

var _old_path: String
var _old_id: StringName
var _old_cleared: Dictionary
var _old_hero_cleared: Dictionary
var _old_open_all: bool
var _mains: Array[Node] = []


func before_test() -> void:
	_old_path = GameSettings.settings_path
	_old_id = GameSettings.difficulty_id
	_old_cleared = GameSettings.level_cleared
	_old_hero_cleared = GameSettings.hero_cleared
	_old_open_all = GameSettings.test_open_all
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}  # 보통 깸으로 센다 (DifficultyUnlock.cleared_at): 전체 시험에서 앞 스위트가 남긴 깸이 어려움을 열지 않게
	GameSettings.test_open_all = false
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.difficulty_id = &"normal"


func after_test() -> void:
	# main.tscn은 새 설정에서 첫 화면·고르기를 기다리며 트리를 멈춘다 (StartFlow._hold). 안 풀면 시험은 다 통과해도
	# Godot가 끝나지 않는다 (클라우드 60분 시간 넘김, PC도 재현) — 다른 main.tscn 시험처럼 풀고 지운다.
	get_tree().paused = false
	for m in _mains:
		if is_instance_valid(m):
			m.free()
	_mains.clear()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old_path
	GameSettings.difficulty_id = _old_id
	GameSettings.level_cleared = _old_cleared
	GameSettings.hero_cleared = _old_hero_cleared
	GameSettings.test_open_all = _old_open_all


## main.tscn을 붙이고 after_test가 풀고 지우게 적어 둔다.
func _add_main(m: Node) -> Node:
	add_child(m)
	_mains.append(m)
	return m


## 모든 영웅이 모든 전장의 보통·어려움 칸을 깬 것으로 (어려움·지옥이 어디서나 열림).
func _open_everything() -> void:
	for f in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:
		var h: HeroData = load("res://data/heroes/%s.tres" % f)
		for owner_file in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:
			var o: HeroData = load("res://data/heroes/%s.tres" % owner_file)
			for lv in [0, 1]:
				for sid in o.campaign.ids():
					DifficultyUnlock.mark(h.id, lv, sid)


func test_three_levels_load_in_order_with_korean_titles() -> void:
	var l := DifficultyList.get_default()
	assert_int(l.entries.size()).is_equal(3)
	var titles: Array[String] = []
	for i in 3:
		assert_int(l.entries[i].level).is_equal(i)
		titles.append(l.entries[i].title)
		assert_str(l.entries[i].summary).is_not_empty()
	assert_array(titles).is_equal(["보통", "어려움", "지옥"])
	assert_int(l.level_of(&"hell")).is_equal(2)
	assert_int(l.level_of(&"모르는 것")).is_equal(0)  # 모르는 id는 보통


func test_locked_by_default_and_next_cycles_open_ones() -> void:
	var l := DifficultyList.get_default()
	assert_bool(l.all_open).is_false()  # 출시: 어려움·지옥은 전장마다 깨서 연다 (DifficultyUnlock)
	assert_str(l.next_id(&"normal")).is_equal("normal")  # 조건 없이 보면 보통만 열려 그대로
	l = l.duplicate()
	l.all_open = true  # 시험·디버그용 모두 열기
	assert_str(l.next_id(&"normal")).is_equal("hard")
	assert_str(l.next_id(&"hard")).is_equal("hell")
	assert_str(l.next_id(&"hell")).is_equal("normal")


func test_choice_is_saved_and_loaded() -> void:
	_open_everything()
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	assert_str(DifficultyPick.press(yi, yi)).is_equal("hard")
	GameSettings.difficulty_id = &"normal"
	GameSettings.load_settings()
	assert_str(GameSettings.difficulty_id).is_equal("hard")


func test_run_config_follows_choice_unless_set_by_hand() -> void:
	_open_everything()
	GameSettings.difficulty_id = &"hell"
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_add_main(m)
	assert_int(m.run_config.difficulty_level).is_equal(2)  # 판 시작 때 고른 난이도를 따라감
	m.queue_free()
	await get_tree().process_frame
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	scene.run_config = scene.run_config.duplicate()
	scene.run_config.difficulty_level = 1  # 시험이 직접 정하면 그 값
	_add_main(scene)
	assert_int(scene.run_config.difficulty_level).is_equal(1)
	scene.queue_free()


## 전장 고르기에서 난이도를 바꾼 뒤 판이 시작되면 그 값이 닿는다 (_ready에서만 채우면 바꾸기 전 값이 남음).
func test_changing_difficulty_before_the_run_starts_reaches_the_run() -> void:
	_open_everything()
	GameSettings.difficulty_id = &"normal"
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_add_main(m)
	assert_int(m.run_config.difficulty_level).is_equal(0)
	var h: HeroData = m.player.hero
	DifficultyPick.press(h, h)  # 전장 고르기에서 어려움으로
	DifficultyPick.press(h, h)  # 지옥으로
	m.begin_run()
	assert_int(m.run_config.difficulty_level).is_equal(2)
	m.queue_free()


func test_button_cycles_and_sits_bottom_right_clear_of_others() -> void:
	var sel := StageSelect.new()
	var vp := Vector2(1080, 1920)
	sel.size = vp
	var r := DifficultyPick.rect(vp)
	assert_float(r.end.x).is_less_equal(vp.x - 23.0)
	assert_float(r.position.y).is_greater(vp.y * 0.6)  # 아래쪽 엄지 자리
	assert_bool(r.intersects(sel.change_rect())).is_false()
	assert_bool(r.intersects(sel.expedition_rect())).is_false()
	assert_int(sel.what_at(r.get_center())).is_equal(-4)
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	sel.hero = yi
	sel.view_hero = yi
	sel.press(-4)
	assert_str(GameSettings.difficulty_id).is_equal("normal")  # 아무것도 안 깼으면 보통 그대로
	_open_everything()
	sel.press(-4)
	assert_str(GameSettings.difficulty_id).is_equal("hard")
	sel.press(-4)
	sel.press(-4)
	assert_str(GameSettings.difficulty_id).is_equal("normal")
	sel.free()


## 사용자 18.2 "난이도 안 눌러지네": 닫힌 단계 앞에서 누르면 아무 반응 없이 보통 그대로였다 — 왜 잠겼는지 아래 줄에 뜬다.
## 열린 단계로 바뀔 때는 안내 없이 바로 바뀐다. 손가락 누름(handle_touch)으로, 기본·폴드 안쪽·폴드 겉 화면 셋.
func test_locked_press_says_why_open_press_switches() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var hard := DifficultyList.get_default().entry(&"hard")
	var hell := DifficultyList.get_default().entry(&"hell")
	for vp in [Vector2(720, 1280), Vector2(1150, 1280), Vector2(720, 1700)]:  # 기본·폴드 안쪽·폴드 겉 (stretch expand)
		GameSettings.level_cleared = {}
		GameSettings.hero_cleared = {}
		GameSettings.difficulty_id = &"normal"
		var sel := StageSelect.new()
		sel.size = vp
		sel.hero = yi
		sel.view_hero = yi
		sel.visible = true
		var at := DifficultyPick.rect(vp).get_center()
		assert_int(sel.what_at(at)).override_failure_message("%s" % vp).is_equal(-4)
		sel.handle_touch(0, at, true)
		assert_bool(sel.handle_touch(0, at, false)).is_true()
		assert_str(GameSettings.difficulty_id).is_equal("normal")
		assert_str(sel.notice).contains(hard.unlock_hint)  # 잠김: 여는 조건 글
		for sid in yi.campaign.ids():
			DifficultyUnlock.mark(yi.id, 0, sid)  # 보통을 다 깸 → 어려움 열림, 지옥 닫힘
		sel.notice = ""
		sel.handle_touch(0, at, true)
		sel.handle_touch(0, at, false)
		assert_str(GameSettings.difficulty_id).is_equal("hard")  # 열린 단계는 바로
		assert_str(sel.notice).is_empty()
		sel.handle_touch(0, at, true)
		sel.handle_touch(0, at, false)
		assert_str(GameSettings.difficulty_id).is_equal("normal")  # 지옥 앞에서 돌아옴
		assert_str(sel.notice).contains(hell.unlock_hint)
		sel.free()
