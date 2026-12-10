extends GdUnitTestSuite
## 평타 재생 곡선 (12-10 사용자 '광개토 연타 부자연스럽다' 안 가): 닿을 때까지 빠르게, 뒤는 다음 탭까지 흐름 (끝에서 얼지 않음).


func test_seconds_fast_to_contact_slow_after() -> void:
	assert_float(SwingFollow.seconds(6, 16.0, 3, 1.25, -1.0)).is_equal_approx(0.3, 0.0001)  # 예전: 한 빠르기
	var s := SwingFollow.seconds(6, 16.0, 3, 1.25, 0.65)
	assert_float(s).is_equal_approx(3.0 / 16.0 / 1.25 + 3.0 / 16.0 / 0.65, 0.0001)
	assert_float(SwingFollow.speed_at(2, 3, 1.25, 0.65)).is_equal(1.25)
	assert_float(SwingFollow.speed_at(3, 3, 1.25, 0.65)).is_equal(0.65)
	assert_float(SwingFollow.speed_at(5, -1, 1.25, 0.65)).is_equal(1.25)
	var f := SwingFollow.fit(6, 16.0, 3, 1.25, 0.44, 0.45)  # 0.15초에 닿고 남은 0.29초에 3칸
	assert_float(f).is_equal_approx(3.0 / 16.0 / 0.29, 0.01)
	assert_float(SwingFollow.fit(6, 16.0, 3, 1.25, 5.0, 0.45)).is_equal(0.45)  # 너무 길면 하한
	assert_float(SwingFollow.fit(6, 16.0, 3, 1.25, 0.1, 0.45)).is_equal(1.25)  # 짧으면 swing_speed


func test_swing_fills_the_tap_gap_without_freezing() -> void:  # 휘두르는 그림이 다음 탭 간격을 채운다 (얼어 있는 끝 자세 ≤ 0.05초)
	for id in ["gwanggaeto", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var b := h.blade_bite
		var sheet := h.sprite_sheet
		var a := h.attack
		for k in 3:
			var anim: String = ["attack", "attack2", "attack3"][k]
			var i := sheet.anim_names.find(anim)
			var gap := a.melee_interval * a.step_gap_mults[mini(k, a.step_gap_mults.size() - 1)]
			var fol := SwingFollow.fit(sheet.frame_count(anim), sheet.fps[i], sheet.strike_frame(anim), b.swing_speed, gap, b.follow_speed)
			var secs := SwingFollow.seconds(sheet.frame_count(anim), sheet.fps[i], sheet.strike_frame(anim), b.swing_speed, fol)
			assert_float(gap - secs).override_failure_message("%s %s gap %.3f swing %.3f" % [id, anim, gap, secs]).is_less_equal(0.05)
			assert_float(secs).override_failure_message("%s %s" % [id, anim]).is_less(gap + 0.25)  # 너무 늘이지 않음


func test_gwanggaeto_leap_shows_takeoff_and_air() -> void:
	var m := load("res://data/heroes/body_motion/gwanggaeto_leap.tres") as BodyMotionData
	assert_int(m.leap_from_frame).is_greater_equal(0)
	assert_int(m.leap_peak_frame).is_greater(m.leap_from_frame)
	assert_float(m.leap_up).is_equal_approx(0.12, 0.001)  # 착지 = 피해 시각 (QuakeSkill.land_delay): 그대로
	assert_float(m.leap_rise_share).is_between(0.3, 0.9)


func test_lift_always_returns_to_ground() -> void:  # 부드러운 뜸이 물리가 쉬는 틈에도 몫을 버리지 않는다 (그림이 몸 위에 남던 것)
	var view: PlayerView = auto_free(PlayerView.new())
	view.position = Vector2(5, 7)
	BodyMotion.lift(view, -30.0)
	assert_float(view.position.y).is_equal_approx(-23.0, 0.001)
	BodyMotion.lift(view, -64.0)
	BodyMotion.lift(view, 0.0)
	assert_vector(view.position).is_equal_approx(Vector2(5, 7), Vector2.ONE * 0.001)
