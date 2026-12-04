extends GdUnitTestSuite
## 겹친 근접 졸병 띠 예고 (TelegraphOverlap): 먼저 칠 하나만 채우고 나머지는 가늘게.


func _band(id: int, from: Vector2, to: Vector2, left: float) -> Dictionary:
	return {"id": id, "a": from, "b": to, "half": 25.0, "left": left}


func test_only_soonest_of_crossing_bands_stays_full() -> void:
	var quiet := TelegraphOverlap.pick([
		_band(1, Vector2(-100, 0), Vector2(70, 0), 0.5),
		_band(2, Vector2(0, -100), Vector2(0, 70), 0.2),
		_band(3, Vector2(-80, -80), Vector2(60, 60), 0.4)], 0.8)
	assert_array(quiet.keys()).contains_exactly_in_any_order([1, 3])


func test_apart_bands_all_stay_full() -> void:
	var quiet := TelegraphOverlap.pick([
		_band(1, Vector2(0, 0), Vector2(150, 0), 0.5),
		_band(2, Vector2(0, 200), Vector2(150, 200), 0.2)], 0.8)
	assert_dict(quiet).is_empty()


func test_chain_gives_each_cluster_one_full_band() -> void:
	# 1—2는 겹치고 2—3도 겹치지만 1—3은 떨어짐: 2가 가늘어도 3은 대표 1과 안 겹치므로 채움
	var quiet := TelegraphOverlap.pick([
		_band(1, Vector2(0, 0), Vector2(150, 0), 0.1),
		_band(2, Vector2(0, 35), Vector2(150, 35), 0.2),
		_band(3, Vector2(0, 70), Vector2(150, 70), 0.3)], 0.8)
	assert_array(quiet.keys()).contains_exactly([2])


func test_same_time_is_broken_by_id() -> void:
	var quiet := TelegraphOverlap.pick([
		_band(9, Vector2(-100, 0), Vector2(70, 0), 0.3),
		_band(4, Vector2(0, -100), Vector2(0, 70), 0.3)], 0.8)
	assert_array(quiet.keys()).contains_exactly([9])


func test_thin_rim_draws_less_than_full_rim() -> void:
	var s := TelegraphStyleData.default()
	assert_bool(s.overlap_thin).is_true()
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.BAND, 170.0, 25.0, s)
	var thin: Array = TelegraphPaint._thin(pts, s, 7.0)
	var full: Array = TelegraphPaint._brush(pts, s, false, false, 7.0)
	assert_int((thin[0] as PackedInt32Array).size()).is_greater(0)
	assert_int((thin[0] as PackedInt32Array).size()).is_less((full[0] as PackedInt32Array).size())
	var col: Color = thin[2][0]
	assert_float(col.r).is_greater(col.g * 2.0)  # 붉은 붓 테
