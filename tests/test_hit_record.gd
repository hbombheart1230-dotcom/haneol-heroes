extends GdUnitTestSuite
## 맞은 기록 (18.1, HitRecord·HitRecordLog): 친 적을 남기고, 꼬리표는 우리말, 칸 수가 맞고, 판이 끝나면 파일이 남는다.
## 맞은 순간 화면 표시(HitCue)는 12-15에 뺐다 (사용자) — 화면에 붙는 것이 없어야 한다. 시험판(디버그 빌드)만 — headless는 force 없으면 꺼짐.

const TEST_DIR := "user://hitlog_test"


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.test_open_all = false
	GameSettings.save_settings()
	HitRecordLog.dir = TEST_DIR
	HitLog.cur = null
	_clear()


func after_test() -> void:
	_clear()
	HitRecordLog.force = false
	HitRecordLog.dir = HitRecordLog.DIR
	HitLog.cur = null
	GameSettings.test_open_all = false
	GameSettings.lesson_heroes = PackedStringArray()
	get_tree().paused = false
	GameTime.reset()


func _clear() -> void:
	for n in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(n))


func test_off_in_headless_unless_forced() -> void:
	assert_bool(HitRecordLog.enabled()).is_false()
	HitRecordLog.force = true
	assert_bool(HitRecordLog.enabled()).is_true()


## 맞을 때 '지금 치는 적'을 옮겨 두고, 치는 적이 없으면(장판·불길) 비운다.
func test_hit_log_keeps_the_striker() -> void:
	var log := HitLog.new()
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	HitLog.cur = e
	log.note(&"attack")
	assert_object(log.src).is_same(e)
	HitLog.cur = null
	log.note(&"poison")
	assert_object(log.src).is_null()
	assert_int(log.total).is_equal(2)  # 세기는 그대로


func test_tags_are_korean_and_counter_wins() -> void:
	assert_str(HitRecord.tag_of(&"contact", "-", false)).is_equal("몸통")
	assert_str(HitRecord.tag_of(&"arrow", "lead", true)).is_equal("화살 · 화면 밖")
	assert_str(HitRecord.tag_of(&"attack", "punish", false)).is_equal("반격")
	assert_str(HitRecord.tag_of(&"arrow", "dash_end", false)).is_equal("반격")
	assert_str(HitRecord.tag_of(&"poison", "-", false)).is_equal("장판")
	assert_str(HitRecord.tag_of(&"attack", "-", false)).is_equal("근접")
	for t: String in HitRecord.TAGS.values():
		assert_bool(RegEx.create_from_string("[A-Za-z]").search(t) == null).is_true()  # 화면 글자는 우리말만


## 가림: 영웅 바로 위(뒤)에 선 적, 또는 앞(아래)에 그려지는 다른 적 밑.
func test_hidden_under_hero_or_front_enemy() -> void:
	var p: Node2D = auto_free(Node2D.new())
	var e: Node2D = auto_free(Node2D.new())
	var front: Node2D = auto_free(Node2D.new())
	p.global_position = Vector2(100, 100)
	e.global_position = Vector2(100, 80)
	assert_bool(HitRecord.hidden(e, p, [])).is_true()
	e.global_position = Vector2(100, 120)  # 영웅보다 앞(아래)이면 보인다
	assert_bool(HitRecord.hidden(e, p, [])).is_false()
	e.global_position = Vector2(300, 100)
	front.global_position = Vector2(305, 110)
	assert_bool(HitRecord.hidden(e, p, [e, front])).is_true()


## 실제 판: 맞으면 한 줄(칸 수 = 머리 줄), 친 적 이름이 남고, 판이 끝나면 파일이 남는다. 화면 표시(HitCue)는 붙지 않는다 (12-15 뺌).
func test_real_run_writes_lines_and_no_hit_cue() -> void:
	HitRecordLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("HitRecordLog") as HitRecordLog
	assert_object(log).is_not_null()
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var p: Player = main.player
	assert_object(main.hud.get_node_or_null("HitCue")).is_null()  # 맞은 까닭 표시는 뺐다 (12-15)
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/archer.tres")
	main.add_child(e)
	e.global_position = p.global_position + Vector2(60, 0)
	HitLog.cur = e
	p.apply_hit(3, &"arrow")
	HitLog.cur = null
	await get_tree().process_frame  # 기록은 프레임 끝에 (원인이 적힌 뒤)
	assert_int(log.lines.size()).is_equal(1)
	var cols := log.lines[0].split(",")
	assert_int(cols.size()).is_equal(HitRecord.COLUMNS.size())
	assert_str(cols[HitRecord.COLUMNS.find("enemy")]).is_equal(String(e.data.id))
	assert_str(cols[HitRecord.COLUMNS.find("cause")]).is_equal("arrow")
	assert_str(cols[HitRecord.COLUMNS.find("rank")]).is_equal("grunt")
	main.state.player_died()
	await get_tree().process_frame
	assert_str(log.path).is_not_empty()
	var text := FileAccess.get_file_as_string(log.path)
	assert_str(text).contains("result=짐")
	assert_str(text).contains(" rec=%d toggles=" % HitRecord.VERSION)
	assert_str(text).contains(HitRecord.header())
	main.queue_free()
	await get_tree().process_frame


## 설정 아래 '시험' 단추: 시험판에서만 눌리고, 다른 단추와 겹치지 않고 판 안에 있다. 시험 화면 첫 줄은 모두 열기 (맞은 까닭 줄은 12-15에 뺌).
func test_settings_button_toggles_only_in_test_build() -> void:
	var s: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(s)
	s.size = Vector2(720, 1280)
	s.tests.size = s.size
	for w: float in [600.0, 720.0]:  # 좁은 화면(폭 644 밑)에서도 '만든 이들'과 안 겹친다
		s.size = Vector2(w, 1280)
		var t := s.test_rect()
		assert_bool(s.panel_rect().encloses(t)).is_true()
		for o: Rect2 in [s.credits_rect(), s.close_rect(), s.exit_rect(), s.share_rect()]:
			assert_bool(t.intersects(o)).override_failure_message(str(w)).is_false()
		assert_bool(s.share_rect().intersects(s.credits_rect())).override_failure_message(str(w)).is_false()
	s.size = Vector2(720, 1280)
	var r := s.test_rect()
	s.open()
	s.handle_touch(0, r.get_center(), true)
	s.handle_touch(0, r.get_center(), false)
	assert_bool(s.tests.is_open()).is_false()  # headless(출시와 같은 조건): 단추 없음
	assert_bool(s.is_open()).is_true()
	HitRecordLog.force = true
	s.handle_touch(0, r.get_center(), true)
	s.handle_touch(0, r.get_center(), false)
	assert_bool(s.tests.is_open()).is_true()
	var row := s.tests.row_rect(0).get_center()
	s.tests.handle_touch(0, row, true)
	s.tests.handle_touch(0, row, false)
	assert_bool(GameSettings.test_open_all).is_true()
	s.tests.handle_touch(0, s.tests.close_rect().get_center(), true)
	s.tests.handle_touch(0, s.tests.close_rect().get_center(), false)
	assert_bool(s.tests.is_open()).is_false()
	assert_bool(s.is_open()).is_true()
	s.close()


## 예고 소리 칸 (31): 제 소리 1, 공통 예고음 2, 소리가 정말 없으면 0. 머리줄에 기록 판 번호가 남아 옛 기록(0 = 모름)과 갈린다.
func test_sfx_column_counts_the_common_tell_sound() -> void:
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = preload("res://data/enemies/my_gun_leader.tres")
	add_child(e)
	e.set_physics_process(false)
	var a := e.attack
	a.tell_level = 0
	var d := a.data
	assert_str(String(d.windup_sfx)).is_empty()  # 조총 조장은 제 예고음이 없다
	assert_int(HitRecord.sfx_code(a)).is_equal(2)
	a.data = d.duplicate()
	a.data.windup_sfx = &"e_gun_windup"
	assert_int(HitRecord.sfx_code(a)).is_equal(1)
	a.data = d.duplicate()
	var ai := Enemy.ai_data()
	var keep := ai.attack_sfx
	ai.attack_sfx = {}  # 공통 예고음도 없으면
	var none := HitRecord.sfx_code(a)
	ai.attack_sfx = keep
	assert_int(none).is_equal(0)
	a.data = d
	var row := {"sfx": 2}
	assert_str(HitRecord.line(row).split(",")[HitRecord.COLUMNS.find("sfx")]).is_equal("2")
