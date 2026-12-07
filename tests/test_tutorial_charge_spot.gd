extends GdUnitTestSuite
## 모아 치기 단계의 기술 단추 비춤: 단추를 켠 판에서 그 단계에만, 단추 자리를 가리킨다.


func _main(button: bool) -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false  # 전장 목록이 아니라 바로 판 (앞 스위트가 켜 둔 값이 새도)
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.coach_seen = true  # 조작 안내 화면이 시험을 막지 않게
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.skill_button_enabled = button
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


func _cleanup(main: Node) -> void:
	if main.tutorial_director and main.tutorial_director.run:
		main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	GameSettings.tutorial_done = true
	GameSettings.skill_button_enabled = false
	GameSettings.save_settings()


func test_button_mode_lights_the_skill_button_only_on_the_charge_step() -> void:
	var main := _main(true)
	await get_tree().process_frame
	var ov: TutorialOverlay = main.tutorial_overlay
	var tc := main.get_node("TouchController") as TouchController
	var want := Rect2(tc.skill_button_center() - Vector2.ONE * tc.skill_button_radius, Vector2.ONE * tc.skill_button_radius * 2.0)
	assert_bool(ov.charge_spot.is_valid()).is_true()  # 비어 있지 않은 Callable
	assert_bool(ov.spot_rect(&"skill_charge") == want).is_true()  # 단추 자리를 그대로
	for ev in [&"move", &"skill_tap", &"skill_dash", &"evade", &"skill_counter", &"upgrade"]:
		assert_bool(ov.spot_rect(ev).size == Vector2.ZERO).override_failure_message("다른 단계에 비춤: %s" % ev).is_true()
	_cleanup(main)


func test_banner_leaves_the_lit_button_clear() -> void:
	var main := _main(true)
	await get_tree().process_frame
	var ov: TutorialOverlay = main.tutorial_overlay
	var tc := main.get_node("TouchController") as TouchController
	TutorialDriver.skip_to(main.tutorial_director.run, &"skill_charge")
	var button := Rect2(tc.skill_button_center() - Vector2.ONE * tc.skill_button_radius, Vector2.ONE * tc.skill_button_radius * 2.0)
	assert_bool(ov.banner_rect().intersects(button)).override_failure_message("안내 띠가 비춘 단추를 덮음").is_false()
	_cleanup(main)


func test_hand_mode_does_not_light_anything() -> void:
	var main := _main(false)
	await get_tree().process_frame
	var ov: TutorialOverlay = main.tutorial_overlay
	assert_bool(ov.spot_rect(&"skill_charge").size == Vector2.ZERO).is_true()  # 손 모드의 꾹은 화면 아무 데나
	_cleanup(main)


func test_spot_rect_is_empty_without_a_callable() -> void:
	var ov: TutorialOverlay = auto_free(TutorialOverlay.new())
	assert_bool(ov.spot_rect(&"skill_charge").size == Vector2.ZERO).is_true()


## 16:9 · S20 · Fold 7 겉·안 · 폴드 펼침: 어느 단계에서도 아래 띠가 기술 단추(켬)·기술 표시(끔)를 덮지 않는다.
func test_banner_never_covers_the_skill_area_on_any_step_or_screen() -> void:
	for vp: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680), Vector2(1153, 1280), Vector2(1365, 1280)]:
		for on in [true, false]:
			var ov: TutorialOverlay = auto_free(TutorialOverlay.new())
			add_child(ov)
			ov.size = vp
			var button := Rect2(vp - Vector2(170, 300) - Vector2.ONE * 110.0, Vector2.ONE * 220.0)
			ov.charge_spot = func() -> Rect2: return button if on else Rect2()
			ov.run = TutorialProgress.new(load("res://data/tutorial/controls.tres") as TutorialData)
			var area := button.grow(18.0) if on else SkillButtonDrawer.status_rect(vp)
			var steps := 0
			while not ov.run.is_done() and steps < 20:
				var b := ov.banner_rect()
				assert_bool(b.intersects(area)).override_failure_message("%s 단추=%s %s: 띠 %s가 기술 자리 %s를 덮음" % [vp, on, ov.run.current().event, b, area]).is_false()
				assert_bool(b.intersects(ov.skip_rect())).is_false()
				ov.run.pass_step()
				steps += 1
			assert_int(steps).is_greater(3)
