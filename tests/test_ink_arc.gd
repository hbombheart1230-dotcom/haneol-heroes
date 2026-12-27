extends GdUnitTestSuite
## 붓 호(InkPaint.arc)를 눕히고 옮기기 (33): 부르는 쪽의 자리표가 사라져 필살 답 테두리가 대장 발밑에, 눕힌 고리가 동그랗게 그려졌다.


func test_the_arc_sits_on_a_flat_ellipse_around_its_center() -> void:
	var c := Vector2(2000, 1500)
	for i in 12:
		var a := TAU * i / 12.0
		var p := InkPaint.arc_piece(c, 58.0, a, 1.0, 0.6)
		var q := Vector2(p.x, p.y) - c
		assert_float(Vector2(q.x, q.y / 0.6).length()).is_equal_approx(58.0, 0.01)
		var next := InkPaint.arc_piece(c, 58.0, a + 0.01, 1.0, 0.6)
		assert_float(absf(angle_difference((Vector2(next.x, next.y) - Vector2(p.x, p.y)).angle(), p.z))).is_less(0.05)  # 획은 타원을 따라 눕는다


func test_a_round_arc_is_unchanged() -> void:
	var p := InkPaint.arc_piece(Vector2(10, 20), 30.0, 0.7, -1.0, 1.0)
	assert_vector(Vector2(p.x, p.y)).is_equal_approx(Vector2(10, 20) + Vector2.from_angle(0.7) * 30.0, Vector2(0.001, 0.001))
	assert_float(p.z).is_equal_approx(0.7 - PI * 0.5, 0.001)
	assert_float(p.w).is_equal_approx(1.0, 0.0001)
