extends GdUnitTestSuite
## 죽림공 대나무 넘어짐 그림의 셈: 서 있다가 점점 빨리 눕고, 휘었다가 닿은 뒤 떨다 멎는다. 대장 쪽 줄기는 하나.


func _fall() -> PilsalBambooFall:
	var n: PilsalBambooFall = auto_free(PilsalBambooFall.new())
	n.base = Vector2(100, 100)
	n.aim = PilsalBambooFall.sideways(Vector2(0, -95))
	n.over = Vector2(100, -150)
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
	for i in PilsalBambooFall.LENGTHS.size():
		assert_float(n._ropes[i].points[6].distance_to(n.rod(i)[1])).override_failure_message("줄기 %d" % i).is_less(3.0)  # 멎음


## 대장 것 하나만 그의 몸 위를 지난다: 어느 쪽에 서 있어도 첫 줄기는 가슴에서 25px 안, 나머지는 90px 넘게 비켜 눕는다 (CLEAR).
func test_only_one_stem_lands_on_him() -> void:
	for way: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0.7, -0.7), Vector2(-0.7, 0.7)]:
		var n: PilsalBambooFall = auto_free(PilsalBambooFall.new())
		n.base = Vector2.ZERO
		n.aim = PilsalBambooFall.sideways(way * 95.0)
		n.over = way * 205.0 + Vector2(0, -30)
		for i in 120:
			n.advance()
		var hits := 0
		for i in PilsalBambooFall.LENGTHS.size():
			var e := n.rod(i)
			var d := Geometry2D.get_closest_point_to_segment(n.over, e[0], e[1]).distance_to(n.over)
			print("[bamboo] %s 줄기 %d: %.0fpx" % [way, i, d])
			if i == 0:
				assert_float(d).override_failure_message(str(way)).is_less(25.0)
			else:
				assert_float(d).override_failure_message("%s 줄기 %d" % [way, i]).is_greater(90.0)
			hits += int(d < 60.0)
		assert_int(hits).override_failure_message(str(way)).is_equal(1)


## 획이 수십 개여도 그리기 호출은 그림 수만큼 (메인 12-23: 5 안).
func test_strokes_are_drawn_in_a_few_calls() -> void:
	var n := _fall()
	add_child(n)
	n.set_process(false)
	var calls := [-1]
	n.draw.connect(func() -> void: calls[0] = n.last_calls)
	for i in 12:
		n.advance()
	n.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	print("[bamboo] 그리기 호출 %d" % calls[0])
	assert_int(calls[0]).is_between(1, 5)
