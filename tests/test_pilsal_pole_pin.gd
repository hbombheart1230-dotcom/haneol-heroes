extends PilsalWindowRig
## 와키 기꺾 당위성 (사용자 12-23): 마지막 군기의 깃대가 날아와 옷자락을 박는다. 판정·시간은 그대로 — 기꺾은 꺾는 순간 열린다.


func _waki() -> Enemy:
	return _open(BossModePick.apply(load("res://data/enemies/waegun_commander.tres")), true, false)


func test_only_a_flag_break_sends_the_pole() -> void:
	var b := _waki()
	BossPilsalAnswer.break_now(b)  # 군기 없이 연 기꺾
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_int(_pins()).is_equal(0)
	_drop()
	b = _waki()
	b.set_meta(PilsalPolePin.FROM, Vector2(300, -80))
	BossPilsalAnswer.break_now(b)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()  # 바로 (깃대를 기다리지 않음)
	assert_int(_pins()).is_equal(1)
	assert_bool(b.has_meta(PilsalPolePin.FROM)).is_false()
	_drop()


func _pins() -> int:
	var n := 0
	for c in sp.get_children():
		n += int(c is PilsalPolePin)
	return n


## 군기 자리에서 떠나 옷자락 자리에 박히고, 떨다 멎는다.
func test_it_flies_from_the_flag_and_sticks() -> void:
	var b := _waki()
	b.set_meta(PilsalPolePin.FROM, Vector2(-320, 60))
	BossPilsalAnswer.break_now(b)
	var pin: PilsalPolePin = null
	for c in sp.get_children():
		if c is PilsalPolePin:
			pin = c
	pin.set_process(false)
	var mid := (pin._pole.points[0] + pin._pole.points[5]) * 0.5
	assert_float(mid.distance_to(Vector2(-320, 60))).is_less(5.0)
	assert_float(pin.side).is_equal(-1.0)  # 날아온 쪽 옷자락
	for i in 20:
		pin.advance()
	assert_bool(pin._landed).is_true()
	assert_vector(pin._pole.points[0]).is_equal_approx(pin.pin, Vector2(2, 2))
	var shake := 0.0
	for i in 12:
		pin.advance()
		shake = maxf(shake, pin._pole.points[5].distance_to(pin.rod()[1]))
	assert_float(shake).is_greater(6.0)
	for i in 40:
		pin.advance()
	assert_float(pin._pole.points[5].distance_to(pin.rod()[1])).is_less(4.0)
	assert_float(pin._freed).is_equal(-1.0)  # 기꺾 동안은 박힌 채
	b.remove_meta(BossBreak.UNTIL)
	pin.advance()
	assert_float(pin._freed).is_greater(0.0)
	_drop()
