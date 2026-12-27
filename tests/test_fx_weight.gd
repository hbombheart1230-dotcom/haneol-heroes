extends GdUnitTestSuite
## 적 효과의 등급 무게 (33, FxWeightData): 폭 배율, 판정 밖 15% 상한, 맞는 순간 사본.


func test_width_grows_by_tier_from_stage_two() -> void:
	var w := FxWeightData.data()
	assert_float(w.width(1)).is_equal_approx(1.0, 0.001)
	assert_float(w.width(2)).is_equal_approx(1.12, 0.001)
	assert_float(w.width(3)).is_equal_approx(1.25, 0.001)
	assert_float(w.width(4)).is_equal_approx(1.4, 0.001)


func test_capped_keeps_edge_within_fifteen_percent() -> void:
	var w := FxWeightData.data()
	var k := w.capped(1.4, 80.0, 30.0, 100.0)
	assert_float(80.0 + 30.0 * k).is_less_equal(100.0 * w.over_max + 0.001)
	assert_float(w.capped(1.4, 110.0, 30.0, 100.0)).is_equal_approx(1.0, 0.001)  # 이미 넘침: 더 안 키움
	assert_float(w.capped(1.4, 20.0, 30.0, 100.0)).is_equal_approx(1.4, 0.001)


func test_hit_copy_is_thicker_and_leaves_source() -> void:
	var w := FxWeightData.data()
	var h := load("res://data/vfx/hit/galohan_chop.tres") as BossHitData
	var thick := h.thick  # 갈로한은 줄기를 안 쓰지만 사본 셈은 그대로
	var out := w.hit(h, 4)
	assert_float(out.thick).is_equal_approx(thick * w.line_k(4), 0.001)
	assert_float(h.thick).is_equal_approx(thick, 0.001)
	assert_float(out.rise).is_equal_approx(h.rise, 0.001)
	assert_object(w.hit(h, 1)).is_same(h)
	assert_object(w.hit(h, 4)).is_same(out)


func test_tier_four_adds_a_layer_instead_of_widening() -> void:
	var w := FxWeightData.data()
	assert_float(w.line_k(4)).is_equal_approx(w.line_k(3), 0.001)
	assert_int(w.again(3)).is_equal(0)
	assert_int(w.again(4)).is_equal(1)
	assert_float(w.again_radius).is_less_equal(w.over_max)


