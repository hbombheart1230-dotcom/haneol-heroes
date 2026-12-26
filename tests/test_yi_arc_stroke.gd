extends GdUnitTestSuite
## 칼바람 휜 획 (32 한 붓): 길이 두 끝을 지나고 불룩한 쪽으로 휜다.

func test_cut_path_runs_through_both_ends_and_bulges_out() -> void:
	var n := YiArcStroke.new()
	n.pts = PackedVector2Array([Vector2.ZERO, Vector2(50, -20), Vector2(100, 0)])
	assert_vector(n.point(0.0)).is_equal(Vector2.ZERO)
	assert_vector(n.point(1.0)).is_equal(Vector2(100, 0))
	assert_float(n.point(0.5).y).is_equal_approx(-20.0, 0.01)
	n.free()


func test_timed_copy_is_cached_and_shorter() -> void:
	var base := SwingStripData.new()
	var a := YiArcStroke.timed(base, 0.07, 0.1)
	assert_object(YiArcStroke.timed(base, 0.07, 0.1)).is_same(a)
	assert_float(a.draw).is_equal_approx(0.07, 0.0001)
	assert_float(base.draw).is_equal_approx(0.16, 0.0001)
