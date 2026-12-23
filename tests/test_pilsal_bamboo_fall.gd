extends GdUnitTestSuite
## 죽림공 대나무 넘어짐 그림의 셈: 서 있다가 점점 빨리 눕고, 휘었다가 닿은 뒤 떨다 멎는다. 대장 쪽 줄기는 하나.


func _fall() -> PilsalBambooFall:
	var n: PilsalBambooFall = auto_free(PilsalBambooFall.new())
	n.base = Vector2(100, 100)
	n.aim = PilsalBambooFall.sideways(Vector2(0, -95))
	return n


func test_it_falls_slow_then_fast() -> void:
	assert_float(PilsalBambooFall.tilt(0.0, 0.65)).is_equal(0.0)
	assert_float(PilsalBambooFall.tilt(0.325, 0.65)).is_less(0.2)
	assert_float(PilsalBambooFall.tilt(0.65, 0.65)).is_equal(1.0)
	var up := PilsalBambooFall.tip(Vector2.RIGHT, 400.0, 0.0)
	assert_vector(up).is_equal_approx(Vector2(0, -400), Vector2.ONE)
	var down := PilsalBambooFall.tip(Vector2.RIGHT, 400.0, 1.0)
	assert_vector(down).is_equal_approx(Vector2(400, 0), Vector2.ONE)


func test_it_never_falls_straight_up_or_down_the_screen() -> void:
	for to: Vector2 in [Vector2(0, -95), Vector2(3, 95), Vector2(-60, 70), Vector2(95, 0)]:
		assert_float(absf(PilsalBambooFall.sideways(to).x)).is_greater(0.35)


func test_stems_bend_then_come_to_rest() -> void:
	var n := _fall()
	var bent := 0.0
	for i in 39:  # 0.65초
		n.advance()
		var ends := n.rod(0)
		bent = maxf(bent, n._ropes[0].points[6].distance_to(ends[1]))
	assert_float(bent).is_greater(15.0)  # 끝이 뒤처져 휜다
	assert_float(bent).is_less(200.0)
	for i in 60:
		n.advance()
	for i in 3:
		assert_float(n._ropes[i].points[6].distance_to(n.rod(i)[1])).override_failure_message("줄기 %d" % i).is_less(3.0)  # 멎음
