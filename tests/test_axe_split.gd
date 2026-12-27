extends GdUnitTestSuite
## 갈로한 도끼가 가른 땅 (33, AxeSplitFx): 날 쪽이 굵은 금, 가운데를 비운 돌, 4단계는 곁금 하나 더. 판정 밖 15%까지.


func test_galohan_chop_splits_the_ground_and_keeps_the_middle_clear() -> void:
	var h := load("res://data/vfx/hit/galohan_chop.tres") as BossHitData
	assert_object(h.split).is_not_null()
	assert_bool(h.chips).is_false()
	var fx := AxeSplitFx.make(h.split, Vector2.ZERO, Vector2.RIGHT, 100.0, false)
	assert_int(fx._stones.size()).is_equal(h.split.stones.x)
	assert_int(fx._sides.size()).is_equal(h.split.side_cracks.x)
	for s in fx._stones:
		assert_float(absf((s["at"] as Vector2).x)).is_greater(100.0 * AxeSplitFx.CENTER * 0.9)
		assert_float((s["at"] as Vector2).length()).is_less_equal(100.0 * h.split.over + 0.01)
	fx.free()
	var more := AxeSplitFx.make(h.split, Vector2.ZERO, Vector2.RIGHT, 100.0, true)
	assert_int(more._stones.size()).is_equal(h.split.stones.y)
	assert_int(more._sides.size()).is_equal(h.split.side_cracks.y + 1)  # 크게 갈라지는 곁금
	assert_float(more._half[0]).is_greater(more._half[AxeSplitFx.STEPS] * 3.0)  # 날 쪽이 굵고 끝이 가늘게
	more.free()
