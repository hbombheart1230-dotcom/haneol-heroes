extends GdUnitTestSuite
## 화면을 쓰는 장면의 공통 틀 (33): 획이 닿는 때 (길·옆으로 퍼짐·맡는 폭·부채), 무리는 저마다 다른 걸음으로 그리기 한 번.

const VIEW := Vector2(660, 1174)


func _stroke(points: Array[Vector2], from_u: float, to_u: float) -> SetPieceStroke:
	var s := SetPieceStroke.new()
	s.points = PackedVector2Array(points)
	s.from_u = from_u
	s.to_u = to_u
	return s


func test_stroke_lands_where_its_head_is() -> void:
	var s := _stroke([Vector2(0.1, 1.0), Vector2(0.8, 0.7), Vector2(0.2, 0.3), Vector2(0.9, 0.0)], -1.0, -0.2)
	for u: float in [-1.0, -0.8, -0.6, -0.4, -0.2]:
		assert_float(s.land_u(s.head(u, VIEW), VIEW)).override_failure_message("u %.1f" % u).is_equal_approx(u, 0.02)


func test_spread_runs_from_middle_to_both_sides() -> void:
	var s := _stroke([Vector2(0.5, 1.0), Vector2(0.5, 0.0)], -0.9, -0.5)
	s.spread = 0.6
	var mid := s.land_u(VIEW * Vector2(0.5, 0.5), VIEW)
	var side := s.land_u(VIEW * Vector2(0.9, 0.5), VIEW)
	assert_float(mid).is_equal_approx(-0.7, 0.02)
	assert_float(side).is_equal_approx(mid + 0.24, 0.02)
	assert_float(s.land_u(VIEW * Vector2(0.1, 0.5), VIEW)).is_equal_approx(side, 0.02)


func test_rows_take_only_their_reach_and_rest_waits_for_big_hit() -> void:
	var d := SetPieceSweepData.new()
	for row: Array in [[0.8, -0.9], [0.4, -0.5]]:
		var s := _stroke([Vector2(0.0, row[0]), Vector2(1.0, row[0])], row[1], row[1] + 0.2)
		s.reach = 0.2
		d.strokes.append(s)
	assert_float(d.land_u(VIEW * Vector2(0.0, 0.8), VIEW)).is_equal_approx(-0.9, 0.02)
	assert_float(d.land_u(VIEW * Vector2(1.0, 0.4), VIEW)).is_equal_approx(-0.3, 0.02)
	assert_float(d.land_u(VIEW * Vector2(0.5, 0.05), VIEW)).is_equal(0.0)


func test_fan_turns_from_left_to_right() -> void:
	var f := SetPieceFan.new()
	f.points = PackedVector2Array([Vector2(0.5, 1.0)])
	f.from_u = -0.9
	f.to_u = -0.1
	var last := -INF
	for x: float in [0.05, 0.3, 0.5, 0.7, 0.95]:
		var u := f.land_u(VIEW * Vector2(x, 0.6), VIEW)
		assert_float(u).override_failure_message("x %.2f" % x).is_greater(last)
		last = u
	assert_float(f.land_u(VIEW * Vector2(0.5, 0.3), VIEW)).is_equal_approx(-0.5, 0.02)


func test_crowd_members_differ_and_draw_as_one() -> void:
	var d := SetPieceCrowdData.new()
	d.tex = load("res://assets/vfx/ally/ally_fx.png")
	var c := SetPieceCrowd.new(d, 395)
	for i in d.count - 1:
		assert_int(c.cell(i, 0.0)).override_failure_message("이웃 %d: 같은 걸음" % i).is_not_equal(c.cell(i + 1, 0.0))
		assert_float(c.scale[i]).is_not_equal(c.scale[i + 1])
		assert_float(c.speed[i]).is_not_equal(c.speed[i + 1])
	assert_int(c.cell(0, 0.0)).is_not_equal(c.cell(0, 0.2))
	var ci: Node2D = auto_free(Node2D.new())
	add_child(ci)
	c.open()
	for i in d.count:
		c.put(i, Vector2(i * 20, 0), 0.0)
	assert_int(c.flush(ci)).is_equal(d.count)
	c.open()
	assert_int(c.flush(ci)).is_equal(0)
