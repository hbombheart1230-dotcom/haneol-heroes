extends GdUnitTestSuite
## 정음진 넓게 바깥 띠 (31, 메인 12-25): 고리는 안 옮기고 띠만 두꺼워진다 — 순수 셈만.


var _mode := -1


func before_test() -> void:
	_mode = SkillGrowthData.mode
	SkillGrowthData.mode = -1  # 앞 시험이 보통(한 줄 셋)을 남기면 넓게 4장이 3장으로 셈해진다


func after_test() -> void:
	CardFree.cap_all = false
	SkillGrowthData.mode = _mode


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


## 넓게를 고르면 안쪽 줄도 맞는 끝을 따라가고, 다시 불러도 겹쳐 커지지 않는다. 0장과 많이만은 그대로.
func test_the_inner_row_spreads_with_the_edge() -> void:
	for level: int in [0, SkillRows.level_for(0, 3)]:
		var same: OrbitGlyphs = auto_free(OrbitGlyphs.new())
		GlyphRows.spread_inner(same, level)
		assert_float(same.draw_offset).is_equal(0.0)
	var o: OrbitGlyphs = auto_free(OrbitGlyphs.new())
	for i in 2:
		GlyphRows.spread_inner(o, SkillRows.level_for(4, 0))
		assert_float(o.radius + o.draw_offset).is_equal_approx(GlyphRows.edge(o) * GlyphRows.INNER_AT, 0.01)
		assert_float(o.glyph_scale).is_equal_approx(1.0 + GlyphRows.BIG * 4, 0.001)


func test_fourth_wide_card_hits_again_sooner() -> void:
	assert_float(GlyphWideBand.gap_k(SkillRows.pack(1, 3, 0))).is_equal(1.0)
	assert_float(GlyphWideBand.gap_k(SkillRows.pack(1, 4, 0))).is_less(1.0)
	assert_float(GlyphWideBand.gap_k(0)).is_equal(1.0)
