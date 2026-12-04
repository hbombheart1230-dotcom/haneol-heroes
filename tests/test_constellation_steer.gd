extends GdUnitTestSuite
## 세종 성좌진 끌어 고르는 거리 (사용자 14.1 "끌어서 조정하게, 결정권을 길게"): 끈 세기 → 끝점 거리, 가운데 별도 그 안.

const SJ := preload("res://data/heroes/sejong.tres")


func test_data_gives_a_wider_choice_than_the_old_fixed_reach() -> void:
	var cs: ConstellationSkill = SJ.kit.charge
	assert_bool(cs.steers_reach()).is_true()
	assert_float(cs.steer_min_reach).is_less(cs.reach)
	assert_float(cs.steer_max_reach).is_greater(cs.reach * 1.4)
	assert_float(cs.steer_far(0.0)).is_equal(cs.steer_min_reach)
	assert_float(cs.steer_far(1.0)).is_equal(cs.steer_max_reach)


func test_drag_strength_sets_power_and_release_wobble_keeps_it() -> void:
	var a := ChargeAim.new()
	a.tick(true, Vector2.UP, Vector2.ZERO, 0.35)
	assert_float(a.power).is_equal(1.0)  # 끌기 전엔 1 (자동이라 쓰지 않음)
	a.tick(true, Vector2.UP, Vector2(0.36, 0.0), 0.35)  # 문턱 바로 위 = 가장 가까이
	assert_float(a.power).is_less(0.05)
	a.tick(true, Vector2.UP, Vector2(0.0, -1.0), 0.35)
	assert_float(a.power).is_equal_approx(1.0, 0.001)
	a.tick(true, Vector2.UP, Vector2(0.0, -0.675), 0.35)
	assert_float(a.power).is_equal_approx(0.5, 0.001)
	a.tick(true, Vector2.UP, Vector2(0.1, 0.0), 0.35)  # 뗄 때 작은 흔들림: 그대로
	assert_float(a.power).is_equal_approx(0.5, 0.001)


func test_exact_points_end_at_the_chosen_spot() -> void:
	var cs: ConstellationSkill = SJ.kit.charge
	for far in [cs.steer_min_reach, cs.steer_max_reach]:
		var pts := cs.star_points(Vector2.ZERO, Vector2.UP, cs.max_stars, far, -1.0, true)
		assert_float(pts[pts.size() - 1].length()).is_equal_approx(far, 0.01)
		for p in pts:
			assert_float(p.length()).is_less_equal(far + 0.01)  # 가까이 고르면 가운데 별도 그 안
