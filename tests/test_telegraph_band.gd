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


## 부채도 같은 규칙: 판정 경계에서 BAND_WOBBLE px 안, 꼭짓점 셋 그대로, 닫혔고 삼각형으로 나뉜다 (좁은 부채 포함).
func test_cone_edge_stays_within_the_judgement() -> void:
	for dims in [[190.0, 0.87], [60.0, 0.15], [320.0, 1.57], [24.0, 0.5], [150.0, 2.4], [120.0, 3.0]]:
		var r: float = dims[0]
		var half: float = dims[1]
		var pts := TelegraphPaint._cone_pts(r, half, 18.0)
		var slack := TelegraphPaint.BAND_WOBBLE + 0.01
		var full := TelegraphPaint._sector(Vector2.ZERO, 0.0, half, r)
		full.append(Vector2.ZERO)
		for p in pts:
			var best := INF
			for i in full.size() - 1:
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, full[i], full[i + 1])))
			assert_float(best).is_less_equal(slack)
		for corner in [Vector2.ZERO, Vector2.from_angle(-half) * r, Vector2.from_angle(half) * r]:
			var near := false
			for p in pts:
				near = near or p.distance_to(corner) < 0.01
			assert_bool(near).override_failure_message("꼭짓점 %s 없음 (r=%s)" % [corner, r]).is_true()
		var open := pts.duplicate()
		open.remove_at(open.size() - 1)
		assert_int(Geometry2D.triangulate_polygon(open).size()).override_failure_message("삼각분할 실패 r=%s half=%s" % [r, half]).is_greater(0)


## 온 바퀴(우두머리 회전 베기 360°): 살 없이 둥근 테 — 예전엔 채움이 삼각분할에 실패해 안 그려졌다.
func test_full_circle_cone_is_a_ring_and_fills() -> void:
	var pts := TelegraphPaint._cone_pts(210.0, deg_to_rad(180.0), 18.0)
	assert_vector(pts[0]).is_equal(pts[pts.size() - 1])
	for p in pts:
		assert_float(p.length()).is_between(210.0 - TelegraphPaint.BAND_WOBBLE - 0.01, 210.0 + TelegraphPaint.BAND_WOBBLE + 0.01)
	pts.remove_at(pts.size() - 1)
	assert_int(Geometry2D.triangulate_polygon(pts).size()).is_greater(0)
