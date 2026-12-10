extends GdUnitTestSuite
## 맞은 기록 (18.1, HitRecord·HitRecordLog·HitCue): 친 적을 남기고, 꼬리표는 우리말, 칸 수가 맞고, 판이 끝나면 파일이 남고,
## 화면 표시는 설정으로만 켜지며 꺼져 있으면 아무것도 그리지 않는다. 시험판(디버그 빌드)만 — headless는 force 없으면 꺼짐.

const TEST_DIR := "user://hitlog_test"


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.hit_cue = false
	GameSettings.save_settings()
	HitRecordLog.dir = TEST_DIR
	HitLog.cur = null
	_clear()


func after_test() -> void:
	_clear()
	HitRecordLog.force = false
	HitRecordLog.dir = HitRecordLog.DIR
	HitLog.cur = null
	GameSettings.hit_cue = false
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


## 실제 판: 맞으면 한 줄(칸 수 = 머리 줄), 친 적 이름이 남고, 판이 끝나면 파일이 남는다. 표시는 꺼져 있으면 안 뜬다.
func test_real_run_writes_lines_and_cue_follows_setting() -> void:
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
	var cue := main.hud.get_node_or_null("HitCue") as HitCue
	assert_object(cue).is_not_null()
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
	assert_bool(cue.shown.is_empty()).is_true()  # 설정이 꺼져 있으면 표시 없음
	GameSettings.hit_cue = true
	p._hurt_cd = 0.0
	p.grant_invulnerability(0.0)
	for i in 30:
		await get_tree().physics_frame  # 맞은 뒤 무적이 풀리게
	HitLog.cur = e
	var hit := p.apply_hit(3, &"arrow")
	HitLog.cur = null
	await get_tree().process_frame
	assert_bool(hit).is_true()
	if hit:
		assert_int(cue.shown.size()).is_equal(1)
		assert_str(String(cue.shown[0]["tag"])).starts_with("화살")
		assert_float((cue.shown[0]["dir"] as Vector2).x).is_greater(0.5)  # 친 적 쪽 (오른쪽)
		await get_tree().create_timer(HitCue.LIFE + 0.2).timeout
		await get_tree().process_frame
		assert_bool(cue.shown.is_empty()).is_true()  # LIFE초 뒤 사라짐
	main.state.player_died()
	await get_tree().process_frame
	assert_str(log.path).is_not_empty()
	var text := FileAccess.get_file_as_string(log.path)
	assert_str(text).contains("result=짐")
	assert_str(text).contains(HitRecord.header())
	main.queue_free()
	await get_tree().process_frame


## 설정 아래 '시험' 단추: 시험판에서만 눌리고, 다른 단추와 겹치지 않고 판 안에 있다. 시험 화면 첫 줄이 맞은 까닭.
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
	assert_bool(GameSettings.hit_cue).is_true()
	s.tests.handle_touch(0, s.tests.close_rect().get_center(), true)
	s.tests.handle_touch(0, s.tests.close_rect().get_center(), false)
	assert_bool(s.tests.is_open()).is_false()
	assert_bool(s.is_open()).is_true()
	s.close()
