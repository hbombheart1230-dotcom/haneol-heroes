extends GdUnitTestSuite
## 조작 안내 화면(코치마크): 데이터, 밝힐 자리·어두운 칸 계산, 세 화면 크기, 닫힘·재개, 첫 실행에서만 열림.

const LIST := preload("res://data/coach/first_run.tres")
## 16:9 · S20 · Fold 7 겉·안 · 폴드 접힘 · 폴드 펼침 (720 폭 기준 확장 가상 화면). 16:9가 가장 낮아 이름표가 기술 단추에 닿기 쉽다.
const SIZES := [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680), Vector2(1153, 1280), Vector2(720, 1845), Vector2(1365, 1280)]

var _saved_paused := false
var _saved_seen := false


func before_test() -> void:
	_saved_paused = get_tree().paused
	_saved_seen = GameSettings.coach_seen
	GameSettings.settings_path = GameSettings.test_path()


func after_test() -> void:
	get_tree().paused = _saved_paused
	GameSettings.coach_seen = _saved_seen


func _screen(vp: Vector2) -> CoachScreen:
	var s: CoachScreen = auto_free(CoachScreen.new())
	s.size = vp
	add_child(s)
	return s


func test_data_is_short_korean_without_numbers_or_red() -> void:
	assert_int(LIST.marks.size()).is_between(1, CoachMarkList.MAX_MARKS)
	for m in LIST.marks:
		assert_str(m.title).is_not_empty()
		assert_bool(m.title.length() <= 8).is_true()
		var all: String = m.title + m.sub
		for bad in ["1번", "2번", "3번", "4번", "첫째", "둘째", "셋째", "넷째"]:  # 순서 번호로 부르지 않는다
			assert_bool(all.contains(bad)).override_failure_message("번호 표현: " + all).is_false()
		if m.kind == CoachMarkData.Kind.HUD:
			assert_bool([&"hero_badge", &"skills", &"settings"].has(m.target)).is_true()
		else:
			assert_float(m.finger_at.x).is_between(0.0, 1.0)
			assert_float(m.finger_at.y).is_between(0.0, 1.0)


func test_settings_gear_is_marked_last_where_the_button_is_drawn() -> void:
	assert_str(String(LIST.marks[-1].target)).is_equal("settings")
	for vp in SIZES:
		var gear: SettingsButton = auto_free(SettingsButton.new())
		gear.size = vp
		var hole := CoachTargets.rect_of(&"settings", vp, false, Vector2.ZERO, 0.0)
		assert_vector(hole.get_center()).is_equal_approx(gear.center(), Vector2.ONE * 0.5)
		assert_float(hole.size.x).is_equal_approx(gear.radius * SettingsButton.ART_SCALE, 0.5)


func test_dim_rects_cover_everything_except_the_holes() -> void:
	var vp := Vector2(720, 1280)
	var holes: Array[Rect2] = [Rect2(10, 10, 200, 100), Rect2(500, 600, 200, 300), Rect2(100, 700, 100, 100)]
	var dim := CoachScreen.dim_rects(vp, holes)
	var dim_area := 0.0
	for r in dim:
		dim_area += r.get_area()
		for h in holes:
			assert_bool(r.intersects(h)).override_failure_message("어두운 칸이 구멍을 덮음").is_false()
	var hole_area := 0.0
	for h in holes:
		hole_area += h.get_area()
	assert_float(dim_area + hole_area).is_equal_approx(vp.x * vp.y, 1.0)  # 어두운 칸 + 구멍 = 전체
	assert_int(CoachScreen.dim_rects(vp, []).size()).is_equal(1)  # 구멍이 없으면 한 장


func _setup(vp: Vector2, button: bool) -> CoachScreen:
	var s := _screen(vp)
	s.list = LIST
	s.button_enabled = button
	s.button_center = vp - Vector2(170, 300)  # TouchController.skill_button_offset 기본
	s.button_radius = 110.0
	return s


func test_holes_labels_and_footer_stay_inside_every_screen_and_do_not_overlap() -> void:
	for vp in SIZES:
		for button in [false, true]:
			var s := _setup(vp, button)
			var screen := Rect2(Vector2.ZERO, vp)
			var holes := s.hole_rects()
			assert_int(holes.size()).is_equal(LIST.marks.filter(func(m: CoachMarkData) -> bool: return m.kind == CoachMarkData.Kind.HUD).size())
			var rects := s.label_rects()
			assert_int(rects.size()).is_equal(LIST.marks.size())
			var tag := "%s 단추=%s" % [vp, button]
			for i in rects.size():
				assert_bool(screen.encloses(rects[i])).override_failure_message("%s: 이름표 %d가 화면 밖 %s" % [tag, i, rects[i]]).is_true()
				for j in range(i + 1, rects.size()):
					assert_bool(rects[i].intersects(rects[j])).override_failure_message("%s: 이름표 %d·%d 겹침" % [tag, i, j]).is_false()
			# 이름표가 손가락 동그라미(반지름 40 + 맥박 6 + 선 반)를 가리지 않는다
			for m in LIST.marks.filter(func(c: CoachMarkData) -> bool: return c.kind == CoachMarkData.Kind.GESTURE):
				var f := s.finger_pos(m.finger_at)
				for r in rects:
					var near := f.clamp(r.position, r.end).distance_to(f)
					assert_bool(near >= 49.0).override_failure_message("%s: 이름표가 '%s' 손가락을 가림" % [tag, m.title]).is_true()
			var foot := s.footer_rect()
			assert_bool(screen.encloses(foot)).override_failure_message("%s: 아래 글이 화면 밖" % tag).is_true()
			for r in rects:
				assert_bool(r.intersects(foot)).override_failure_message("%s: 아래 글이 이름표와 겹침" % tag).is_false()
			for h in holes:
				assert_bool(screen.grow(20.0).encloses(h)).override_failure_message("%s: 밝힌 곳이 화면 밖 %s" % [tag, h]).is_true()
				assert_bool(h.intersects(foot)).override_failure_message("%s: 아래 글이 밝힌 곳과 겹침" % tag).is_false()
				for r in rects:
					assert_bool(r.intersects(h)).override_failure_message("%s: 이름표가 밝힌 곳을 덮음" % tag).is_false()


func test_skills_hole_is_bottom_right_and_labels_leave_it_clear() -> void:
	for vp in SIZES:
		var s := _setup(vp, false)
		var skills := CoachTargets.skills(vp, false, Vector2.ZERO, 0.0)
		assert_float(skills.end.x).is_less_equal(vp.x)
		assert_float(skills.position.y).is_greater(vp.y * 0.8)  # 오른쪽 아래 엄지 자리
		for r in s.label_rects():
			assert_bool(r.intersects(skills)).override_failure_message("%s: 이름표가 기술 자리를 덮음" % vp).is_false()
		# 단추를 켜면 큰 둥근 단추 자리
		var btn := CoachTargets.skills(vp, true, vp - Vector2(170, 300), 110.0)
		assert_float(btn.size.x).is_equal(220.0)


func test_status_rect_matches_where_the_icons_are_drawn() -> void:
	var vp := Vector2(720, 1280)
	var r := SkillButtonDrawer.status_rect(vp)
	for i in SkillButtonDrawer.STATUS_COUNT:
		var c := Vector2(vp.x - SkillButtonDrawer.STATUS_RIGHT - (SkillButtonDrawer.STATUS_COUNT - 1 - i) * SkillButtonDrawer.STATUS_GAP,
			vp.y - SkillButtonDrawer.STATUS_BOTTOM)
		assert_bool(r.has_point(c)).is_true()
		assert_bool(r.has_point(c + Vector2(SkillButtonDrawer.STATUS_R, 0))).is_true()


func test_touch_closes_the_screen_and_restores_the_pause() -> void:
	get_tree().paused = false
	var s := _screen(Vector2(720, 1280))
	var closed := [0]
	s.closed.connect(func() -> void: closed[0] += 1)
	s.open(LIST)
	assert_bool(s.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()  # 열려 있는 동안 판이 멈춘다
	assert_bool(s.handle_touch(0, Vector2(300, 600), true)).is_false()
	assert_bool(s.handle_touch(1, Vector2(300, 600), false)).is_false()  # 다른 손가락의 뗌은 무시
	assert_bool(s.handle_touch(0, Vector2(300, 600), false)).is_true()
	assert_bool(s.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_int(closed[0]).is_equal(1)
	assert_bool(s.handle_touch(0, Vector2.ZERO, false)).is_false()  # 닫힌 뒤엔 아무 일 없음


func test_opening_twice_does_not_lose_the_original_pause_state() -> void:
	get_tree().paused = false
	var s := _screen(Vector2(720, 1280))
	s.open(LIST)
	s.open(LIST)  # 두 번째 호출은 무시 (멈춤 상태를 true로 다시 적지 않는다)
	s.handle_touch(0, Vector2.ZERO, true)
	s.handle_touch(0, Vector2.ZERO, false)
	assert_bool(get_tree().paused).is_false()


func test_close_directly_restores_the_pause_like_the_back_button() -> void:
	get_tree().paused = false
	var s := _screen(Vector2(720, 1280))
	s.open(LIST)
	s.close()  # 안드로이드 뒤로 가기: Main이 이것을 부른다
	assert_bool(s.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_opening_keeps_a_pause_that_was_already_on() -> void:
	get_tree().paused = true  # 설정 화면 등이 이미 멈춘 상태
	var s := _screen(Vector2(720, 1280))
	s.open(LIST)
	s.handle_touch(0, Vector2.ZERO, true)
	s.handle_touch(0, Vector2.ZERO, false)
	assert_bool(get_tree().paused).is_true()  # 열기 전 상태로


func test_first_run_opens_it_once_and_replay_brings_it_back() -> void:
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	assert_object(main.coach_screen).is_not_null()
	assert_bool(main.coach_screen.is_open()).is_true()  # 처음이라 열림
	assert_bool(GameSettings.coach_seen).is_true()
	assert_float(main.tutorial_overlay.modulate.a).is_equal(0.0)  # 아래 안내 띠는 감춤
	main.coach_screen.handle_touch(0, Vector2.ZERO, true)
	main.coach_screen.handle_touch(0, Vector2.ZERO, false)
	assert_bool(main.coach_screen.is_open()).is_false()
	assert_float(main.tutorial_overlay.modulate.a).is_equal(1.0)
	main.queue_free()
	await get_tree().process_frame
	# 두 번째 판은 열리지 않는다
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.save_settings()
	var main2: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main2)
	await get_tree().process_frame
	assert_bool(main2.coach_screen.is_open()).is_false()
	main2.queue_free()
	# 설정 "조작 안내 다시 보기"는 조작 안내 화면도 되돌린다
	GameSettings.replay_tutorial(&"yi_sun_sin")
	assert_bool(GameSettings.coach_seen).is_false()
	GameSettings.tutorial_done = true
	GameSettings.tutorial_full_for = &""
