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
	var pts := TelegraphThin.band_pts(170.0, 25.0, s.seg_px)
	var thin: Array = TelegraphThin.build(pts, s, 7.0)
	var full: Array = TelegraphPaint._brush(TelegraphPaint._rim_pts(TelegraphPaint.Rim.BAND, 170.0, 25.0, s), s, false, false, 7.0)
	assert_int((thin[0] as PackedInt32Array).size()).is_greater(0)
	assert_int((thin[0] as PackedInt32Array).size()).is_less((full[0] as PackedInt32Array).size())
	var red := 0
	var paper := 0
	for c: Color in thin[2]:
		red += int(c.r > c.g * 2.0)  # 안쪽 인주
		paper += int(c.r > 0.8 and c.g > 0.7)  # 한지 밑획
	assert_int(red).is_greater(0)
	assert_int(paper).is_greater(0)


## 12-22: 가는 테의 점·획은 판정 띠 안쪽으로만 (바깥 가장자리가 경계를 넘지 않음).
func test_thin_rim_stays_inside_band() -> void:
	var s := TelegraphStyleData.default()
	var a := 170.0
	var b := 25.0
	var pts := TelegraphThin.band_pts(a, b, s.seg_px)
	for p in pts:
		assert_float(absf(p.y)).is_less_equal(b + 0.001)
		assert_float(p.x).is_between(-0.001, a + 0.001)
	var e: Array = TelegraphThin.build(pts, s, 7.0)
	for p: Vector2 in e[1]:
		assert_float(absf(p.y)).is_less_equal(b + 0.5)
		assert_float(p.x).is_between(-0.5, a + 0.5)
