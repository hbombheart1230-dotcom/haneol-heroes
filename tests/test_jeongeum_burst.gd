extends GdUnitTestSuite
## 정음진 완성 끝 터짐 (12-25): 완성에서만 곧은 별 부챗살 대신 붓 획, 판정 크기 안, 짧게.

const HERO := "res://data/heroes/sejong.tres"


func _tap() -> JeongeumSkill:
	return ((load(HERO) as HeroData).kit.tap as JeongeumSkill).duplicate() as JeongeumSkill  # 올려 둔 자료를 바꾸지 않게 사본


func _fx(radius := 110.0) -> JeongeumBurstFx:
	var fx := JeongeumBurstFx.new()
	fx.data = load("res://data/fx/jeongeum_burst.tres")
	fx._radius = radius
	fx._make_plan()
	return auto_free(fx)


func test_zero_cards_keep_the_old_cast_burst() -> void:
	var s := _tap()
	assert_object(s.end_burst).is_not_null()
	s.vfx_level = 0
	assert_bool(s.skips_cast_burst()).is_false()
	assert_object(s.vfx_cast).is_not_null()  # 별 부챗살 자료는 그대로


func test_full_row_replaces_the_star_burst() -> void:
	var s := _tap()
	s.vfx_level = SkillRows.pack(s.end_burst.min_flair, 3, 3)
	assert_bool(s.skips_cast_burst()).is_true()
	s.vfx_level = SkillRows.pack(s.end_burst.min_flair - 1, 3, 3)
	assert_bool(s.skips_cast_burst()).is_false()


func test_full_row_drops_the_straight_hit_streaks() -> void:
	var s := _tap()
	s.vfx_level = 0
	assert_int(s.effective_hit_style()).is_equal(s.hit_style)  # 0장 그대로
	s.vfx_level = SkillRows.pack(s.end_burst.min_flair, 3, 3)
	assert_int(s.effective_hit_style()).is_equal(6)  # 줄기 없음


func test_six_strokes_start_inside_and_never_leave_105_percent() -> void:
	var fx := _fx(110.0)
	assert_int(fx._plan.size()).is_equal(6)
	for i in 6:
		assert_float(fx.start_at(i).length()).is_equal_approx(110.0 * fx.data.start_k, 0.01)
	assert_float(fx.clamped(Vector2(500, 0)).length()).is_equal_approx(110.0 * fx.data.clamp_out, 0.01)
	assert_float(fx.clamped(Vector2(20, 0)).length()).is_equal_approx(20.0, 0.01)


func test_it_is_short() -> void:
	var fx := _fx()
	assert_float(fx.end_time()).is_less_equal(0.5)
