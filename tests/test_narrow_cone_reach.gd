extends GdUnitTestSuite
## 칼바람 외줄기 (12-24 메인): 좁은 부채(곧게 뻗음)는 둥근 끝 340이 아니라 긴 것의 끝 700까지 — 패 글 '두 배 가까이 멀리'가 참이다.
## 넓은 부채는 지금 그대로 340. 화면 밖은 안 맞게 (12-23)는 둘 다 그 끝에서 지킨다.


func before_test() -> void:
	CardFree.cap_all = true


func after_test() -> void:
	CardFree.cap_all = false


func test_narrow_cone_reaches_to_the_long_cap() -> void:
	var g := SkillGrowthData.get_default()
	var s := BladeStormSkill.new()
	s.cone_deg = 220.0
	assert_float(g.free_cap(s, &"radius")).is_equal(g.free_radius_cap)  # 넓은 부채: 지금 그대로
	s.cone_deg = 220.0 * 0.2  # 외줄기가 부채를 0.2배로
	assert_float(g.free_cap(s, &"radius")).is_equal(g.free_length_cap)
	assert_float(g.free_cap(s, &"radius")).is_greater(s.radius + 264.0)  # 250 + 264 = 514 안 잘림


func test_lance_radius_is_not_cut_at_the_round_cap() -> void:
	var g := SkillGrowthData.get_default()
	var s := BladeStormSkill.new()
	s.cone_deg = 220.0 * 0.2
	s.radius = 250.0 + 264.0
	var c := g.scaled_def(s) as BladeStormSkill
	assert_float(c.radius).is_equal_approx(514.0, 0.5)
	s.cone_deg = 220.0  # 부채가 안 좁아졌으면 둥근 끝에서 잘림 (지금 그대로)
	assert_float((g.scaled_def(s) as BladeStormSkill).radius).is_less_equal(g.free_radius_cap + 0.5)
