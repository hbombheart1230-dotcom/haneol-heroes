extends GdUnitTestSuite
## 정음진 넓게 바깥 띠 (31, 메인 12-25): 고리는 안 옮기고 띠만 두꺼워진다 — 순수 셈만.


func after_test() -> void:
	CardFree.cap_all = false


func test_band_sits_just_outside_the_inner_ring() -> void:
	assert_float(GlyphWideBand.layout_r(110.0, 30.0, 48.0)).is_equal_approx(164.0, 0.01)
	assert_float(GlyphWideBand.layout_r(110.0, 30.0, 144.0)).is_equal_approx(212.0, 0.01)


func test_spot_count_covers_the_ring_and_is_bounded() -> void:
	assert_int(GlyphWideBand.spots(164.0, 24.0)).is_between(6, GlyphWideBand.MAX_SPOTS)
	assert_int(GlyphWideBand.spots(300.0, 1.0)).is_equal(GlyphWideBand.MAX_SPOTS)
	assert_int(GlyphWideBand.spots(10.0, 40.0)).is_equal(6)


func test_cap_limits_reach_only_when_range_is_capped() -> void:
	CardFree.cap_all = false
	assert_float(GlyphWideBand.capped(193.0, 30.0, 192.0)).is_equal(192.0)
	CardFree.cap_all = true
	var cap := SkillGrowthData.get_default().free_radius_cap
	assert_float(193.0 + 30.0 + GlyphWideBand.capped(193.0, 30.0, 192.0)).is_equal_approx(cap, 0.01)
	assert_float(GlyphWideBand.capped(100.0, 30.0, 20.0)).is_equal(20.0)


func test_inner_row_grows_only_with_three_wide_cards() -> void:
	var o: OrbitGlyphs = auto_free(OrbitGlyphs.new())
	assert_bool(GlyphRows.boost_inner(o, SkillRows.level_for(2, 0), 2)).is_false()  # 줄이 둘이면 그대로
	assert_bool(GlyphRows.boost_inner(o, SkillRows.level_for(3, 0), 3)).is_true()
	assert_float(o.glyph_scale).is_equal_approx(GlyphRows.INNER_K, 0.001)
	var p: OrbitGlyphs = auto_free(OrbitGlyphs.new())
	assert_bool(GlyphRows.boost_inner(p, SkillRows.level_for(3, 1), 3)).is_false()  # 많이도 골랐으면 건드리지 않음
	assert_bool(GlyphRows.boost_inner(p, 0, 3)).is_false()  # 0장


func test_fourth_wide_card_hits_again_sooner() -> void:
	assert_float(GlyphWideBand.gap_k(SkillRows.level_for(3, 0))).is_equal(1.0)
	assert_float(GlyphWideBand.gap_k(SkillRows.level_for(4, 0))).is_less(1.0)
	assert_float(GlyphWideBand.gap_k(0)).is_equal(1.0)
