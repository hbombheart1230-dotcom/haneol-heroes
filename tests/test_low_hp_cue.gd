extends GdUnitTestSuite
## 낮은 체력 알림 (12-21 사용자 안 ①): 왼쪽 위 체력 띠가 25% 아래에서 0.2초쯤에 걸쳐 빨강, 처음 떨어질 때 한 번 떨림 (쿨 뒤 다시).


func _cue() -> LowHpCue:
	return LowHpCue.new(HeroHpViewData.new())


func _run(c: LowHpCue, ratio: float, seconds: float) -> int:
	var buzz := 0
	var t := 0.0
	while t < seconds:
		if c.tick(0.016, ratio):
			buzz += 1
		t += 0.016
	return buzz


func test_threshold_and_colour_values_live_in_the_tres() -> void:
	var txt := FileAccess.get_file_as_string(HeroHpViewData.PATH)
	for key in ["low_below", "low_fill", "low_fill_fade", "low_buzz_ms", "low_buzz_amp", "low_buzz_rearm", "edge_blot_reach", "edge_blot_alpha", "low_foot_rim"]:
		assert_bool(txt.contains(key + " =")).override_failure_message(key).is_true()
	var d := HeroHpViewData.get_default()
	assert_float(d.low_below).is_equal_approx(0.25, 0.0001)
	assert_float(d.low_fill_fade).is_between(0.1, 0.35)
	assert_bool(d.low_fill.r > d.low_fill.g * 2.0 and d.low_fill.r > d.low_fill.b * 2.0).is_true()  # 빨강 (보라 아님)


func test_bar_turns_red_smoothly_below_threshold_and_back_above() -> void:
	var c := _cue()
	_run(c, 0.5, 0.5)
	assert_float(c.red).is_equal(0.0)
	c.tick(0.016, 0.2)
	assert_float(c.red).is_between(0.01, 0.2)  # 한 번에 바뀌지 않고
	assert_bool(c.fading(0.2)).is_true()
	_run(c, 0.2, 0.25)
	assert_float(c.red).is_equal(1.0)  # 0.2초쯤 뒤 다 바뀜
	assert_bool(c.fading(0.2)).is_false()
	_run(c, 0.3, 0.25)
	assert_float(c.red).is_equal(0.0)  # 25% 위로 회복하면 원래 색


func test_fill_colour_blends_from_jade_to_red() -> void:
	var c := _cue()
	var jade := Color(0.27, 0.66, 0.55)
	assert_that(c.fill_color(jade, false)).is_equal(jade)
	_run(c, 0.1, 0.5)
	assert_bool(c.fill_color(jade, false).is_equal_approx(c.data.low_fill)).is_true()
	var hurt := c.fill_color(jade, true)
	assert_float(hurt.r).is_greater(c.data.low_fill.r)  # 맞은 직후엔 밝은 빨강
	assert_bool(hurt.r > hurt.g).is_true()


func test_buzz_once_when_crossing_then_again_only_after_cooldown() -> void:
	var c := _cue()
	assert_int(_run(c, 0.6, 1.0)).is_equal(0)
	assert_int(_run(c, 0.2, 3.0)).is_equal(1)  # 처음 떨어질 때 한 번만 (머무는 동안 다시 안 떪)
	_run(c, 0.4, 1.0)
	assert_int(_run(c, 0.2, 1.0)).is_equal(0)  # 쿨(8초) 안에 다시 떨어짐: 안 떪
	_run(c, 0.4, c.data.low_buzz_rearm)
	assert_int(_run(c, 0.2, 1.0)).is_equal(1)  # 쿨 지나 다시 떨어짐: 한 번


func test_no_cue_at_zero_or_when_buzz_is_off() -> void:
	var c := _cue()
	_run(c, 0.5, 0.2)
	assert_int(_run(c, 0.0, 1.0)).is_equal(0)  # 쓰러짐 (0%)은 낮은 체력 알림이 아님
	assert_float(c.red).is_equal(0.0)
	var off := _cue()
	off.data.low_buzz_ms = 0
	assert_int(_run(off, 0.2, 1.0)).is_equal(0)


func test_badge_buzzes_through_haptics_only_when_setting_is_on() -> void:
	var was := GameSettings.haptics_enabled
	var p := Player.new()
	p.health = Health.new()
	p.health.max = 100
	p.health.current = 100
	var b := HeroBadge.new()
	b.player = p
	GameSettings.haptics_enabled = true
	Haptics.last = []
	b.tick(0.016)
	p.health.current = 20
	b.tick(0.016)
	assert_array(Haptics.last).is_equal([b.low.data.low_buzz_ms, b.low.data.low_buzz_amp])
	var b2 := HeroBadge.new()
	b2.player = p
	p.health.current = 100
	b2.tick(0.016)
	GameSettings.haptics_enabled = false
	Haptics.last = []
	p.health.current = 20
	b2.tick(0.016)
	assert_array(Haptics.last).is_empty()  # '타격 진동' 끔
	GameSettings.haptics_enabled = was
	p.health.free()
	p.free()


## 함께 싸우기·아군 지원 다시 채우기용: 판마다 처음 25% 아래로 떨어질 때 한 번만 (다시 올라갔다 떨어져도, 쿨이 지나도 다시 안 냄).
func test_low_hp_entered_fires_once_per_run_with_the_first_buzz() -> void:
	var c := _cue()
	var got := [0]
	c.low_hp_entered.connect(func() -> void: got[0] += 1)
	_run(c, 0.6, 1.0)
	assert_int(got[0]).is_equal(0)
	assert_bool(c.entered).is_false()
	var buzz := c.tick(0.016, 0.2)
	assert_bool(buzz).is_true()  # 첫 진동과 같은 프레임
	assert_int(got[0]).is_equal(1)
	assert_bool(c.entered).is_true()
	_run(c, 0.2, 2.0)
	_run(c, 0.4, c.data.low_buzz_rearm + 1.0)
	assert_int(_run(c, 0.2, 1.0)).is_equal(1)  # 진동은 쿨 뒤 다시
	assert_int(got[0]).is_equal(1)  # 신호는 판에 한 번
	var fresh := _cue()  # 새 판
	var got2 := [0]
	fresh.low_hp_entered.connect(func() -> void: got2[0] += 1)
	_run(fresh, 0.0, 0.5)  # 쓰러짐(0%)은 아님
	assert_int(got2[0]).is_equal(0)
	_run(fresh, 0.1, 0.5)
	assert_int(got2[0]).is_equal(1)


## 발밑 띠도 같은 경계·같은 빨강 (12-21 메인: 두 띠가 다르면 헷갈림). 값은 같은 hero_hp_view.tres.
func test_foot_bar_turns_the_same_red_at_the_same_threshold() -> void:
	var p := Player.new()
	p.health = Health.new()
	p.health.max = 100
	p.health.current = 100
	var bar := HeroHpBar.new()
	bar.player = p
	var badge := HeroBadge.new()
	badge.player = p
	for i in 30:
		bar._process(0.016)
		badge.tick(0.016)
	assert_float(bar.low.red).is_equal(0.0)
	p.health.current = 20
	for i in 30:
		bar._process(0.016)
		badge.tick(0.016)
	assert_float(bar.low.red).is_equal(1.0)
	assert_object(bar.low.data).is_same(badge.low.data)  # 같은 데이터
	var rim := bar.view.data.low_foot_rim
	assert_bool(rim.g > 0.6 and rim.r > rim.b).override_failure_message(str(rim)).is_true()  # 금빛 밑칠 (빨강·보라 아님)
	assert_bool(bar.low.fill_color(bar.view.data.fill, false).is_equal_approx(badge.low.data.low_fill)).is_true()
	bar.free()
	p.health.free()
	p.free()
