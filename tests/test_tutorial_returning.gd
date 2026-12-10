extends GdUnitTestSuite
## 두 번째 영웅부터 줄인 튜토리얼: 일반 조작(걷기·회피·강화 고르기)은 빼고 그 영웅만 다른 기술 단계만.

const DATA := preload("res://data/tutorial/controls.tres")


func _events(d: TutorialData) -> Array:
	return d.steps.map(func(s: TutorialStep) -> StringName: return s.event)


func test_first_hero_sees_the_full_tutorial() -> void:
	assert_object(DATA.for_returning(false)).is_same(DATA)
	assert_int(DATA.steps.size()).is_equal(7)  # 연타와 마무리가 한 단계


func test_returning_hero_sees_only_the_hero_specific_steps() -> void:
	var d := DATA.for_returning(true)
	assert_object(d).is_not_same(DATA)
	assert_array(_events(d)).is_equal([&"skill_tap", &"skill_dash", &"skill_charge", &"skill_counter"])
	assert_array(_events(DATA)).contains([&"move", &"evade", &"upgrade"])  # 원본은 그대로
	assert_str(d.finish_caption).is_equal(DATA.finish_caption)
	assert_float(d.practice_distance).is_equal(DATA.practice_distance)


func test_general_steps_are_the_controls_every_hero_shares() -> void:
	var general := DATA.steps.filter(func(s: TutorialStep) -> bool: return s.general).map(func(s: TutorialStep) -> StringName: return s.event)
	assert_array(general).is_equal([&"move", &"evade", &"upgrade"])


func test_returning_tutorial_still_chains_and_finishes() -> void:
	var p := TutorialProgress.new(DATA.for_returning(true))
	for ev in [&"skill_tap", &"skill_dash", &"skill_charge", &"skill_counter"]:
		p.elapse(5.0)
		assert_bool(p.notify(ev)).is_true()
	assert_bool(p.is_done()).is_true()


func test_replay_from_settings_shows_the_full_tutorial_once() -> void:
	var saved_seen := GameSettings.tutorial_seen_heroes
	var saved_done := GameSettings.tutorial_done
	GameSettings.tutorial_seen_heroes = PackedStringArray(["yi_sun_sin", "sejong"])
	GameSettings.tutorial_full_for = &""
	GameSettings.replay_tutorial(&"sejong")
	assert_str(String(GameSettings.tutorial_full_for)).is_equal("sejong")  # 그 영웅만 (다른 영웅의 판에서 쓰이지 않는다)
	assert_bool(GameSettings.tutorial_seen(&"sejong")).is_false()
	GameSettings.tutorial_full_for = &""
	GameSettings.tutorial_seen_heroes = saved_seen
	GameSettings.tutorial_done = saved_done
