extends GdUnitTestSuite
## 띠 예고의 붓 가장자리 (2026-12-02 그림 검사: 졸병 찌르기 띠가 곧은 선 도형): 출렁임은 판정 경계에서 BAND_WOBBLE px 안,
## 모서리는 판정 그대로, 넓이는 거의 같고 닫힌 꺾은선이다.


func test_band_edge_stays_within_the_judgement() -> void:
	for dims in [[170.0, 25.0], [460.0, 55.0], [260.0, 50.0], [40.0, 6.0]]:
		var a: float = dims[0]
		var b: float = dims[1]
		var pts := TelegraphPaint._band_pts(a, b, 18.0)
		var amp := minf(TelegraphPaint.BAND_WOBBLE, b * 0.12)
		assert_vector(pts[0]).is_equal(pts[pts.size() - 1])  # 닫힘
		for p in pts:
			assert_float(p.x).is_between(-amp - 0.01, a + amp + 0.01)
			assert_float(absf(p.y)).is_less_equal(b + amp + 0.01)
		for corner in [Vector2(0, b), Vector2(a, b), Vector2(a, -b), Vector2(0, -b)]:
			var near := false
			for p in pts:
				near = near or p.distance_to(corner) < 0.01
			assert_bool(near).override_failure_message("모서리 %s 없음" % corner).is_true()


func test_band_edge_is_not_a_straight_line_and_is_stable() -> void:
	var pts := TelegraphPaint._band_pts(400.0, 50.0, 18.0)
	var wavy := 0
	for p in pts:
		if absf(absf(p.y) - 50.0) > 0.5 and p.x > 1.0 and p.x < 399.0:
			wavy += 1
	assert_int(wavy).is_greater(5)
	assert_array(Array(TelegraphPaint._band_pts(400.0, 50.0, 18.0))).is_equal(Array(pts))  # 프레임마다 같은 모양


func test_fill_triangulates() -> void:
	var pts := TelegraphPaint._band_pts(170.0, 25.0, 18.0)
	pts.remove_at(pts.size() - 1)
	assert_int(Geometry2D.triangulate_polygon(pts).size()).is_greater(0)
