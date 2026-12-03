extends GdUnitTestSuite
## 다시 그리기 초당 20번 (2026-12-03): 풀·화면 글. 바뀐 값·급한 연출은 바로.


func test_draws_at_20hz_when_nothing_changes() -> void:
	var p := RedrawPace.new(20.0)
	var n := 0
	for i in 120:  # 60틀 2초
		n += int(p.due(1.0 / 60.0, 7))
	assert_int(n).is_between(38, 42)


func test_20hz_in_real_time_during_slow_motion() -> void:
	var p := RedrawPace.new(20.0)
	Engine.time_scale = 0.25
	var n := 0
	for i in 120:  # 느려진 60틀 2초: delta도 4분의 1
		n += int(p.due(0.25 / 60.0, 7))
	Engine.time_scale = 1.0
	assert_int(n).is_between(38, 42)


func test_change_and_force_draw_at_once() -> void:
	var p := RedrawPace.new(20.0)
	assert_bool(p.due(1.0 / 60.0, [10, 1])).is_true()  # 처음
	assert_bool(p.due(1.0 / 60.0, [10, 1])).is_false()
	assert_bool(p.due(1.0 / 60.0, [9, 1])).is_true()  # 값이 바뀜
	assert_bool(p.due(1.0 / 60.0, [9, 1])).is_false()
	assert_bool(p.due(1.0 / 60.0, [9, 1], true)).is_true()
	assert_bool(p.due(0.0, null)).is_true()  # 종류가 달라져도 오류 없이
	assert_bool(p.due(0.0, null)).is_false()


func test_hud_animating_only_during_effects() -> void:
	var hud: Hud = auto_free(Hud.new())
	assert_bool(hud._animating()).is_false()
	hud.badge.hurt_t = 0.3
	assert_bool(hud._animating()).is_true()
	hud.badge.hurt_t = 0.0
	hud.on_wave_announce(0, false)
	hud._wave_banner.tick(0.1, false)
	assert_bool(hud._animating()).is_true()
