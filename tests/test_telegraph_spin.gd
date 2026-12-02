extends GdUnitTestSuite
## 온 바퀴 부채 예고(우두머리 회전 베기 360°): 가운데에서 겹치는 옆변 때문에 채움 삼각분할이 실패해 안 그려지고,
## 가운데로 살 하나가 그어졌다.


func test_full_circle_fills_and_has_no_spoke() -> void:
	var s := TelegraphStyleData.default()
	for kind_pts in [TelegraphPaint._sector(Vector2.ZERO, 0.4, deg_to_rad(180.0), 210.0),
			TelegraphPaint._rim_pts(TelegraphPaint.Rim.CONE, 210.0, deg_to_rad(180.0), s)]:
		for p in kind_pts:
			assert_float(p.length()).is_between(209.0, 210.01)  # 테도 채움도 판정 원 위, 가운데로 들어오는 점 없음
	assert_int(Geometry2D.triangulate_polygon(TelegraphPaint._sector(Vector2.ZERO, 0.4, PI, 210.0)).size()).is_greater(0)


func test_ordinary_cone_still_starts_at_the_apex() -> void:
	var pts := TelegraphPaint._sector(Vector2(5, 7), 0.0, deg_to_rad(55.0), 200.0)
	assert_int(pts.size()).is_equal(18)
	assert_vector(pts[0]).is_equal(Vector2(5, 7))
