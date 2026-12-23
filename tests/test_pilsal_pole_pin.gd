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


## 다른 대장이 세운 것(모용희 방패 성벽)을 부순 뒤 필살을 풀어도 깃대는 없다 (독립 검토 12-23).
func test_things_other_bosses_plant_send_no_pole() -> void:
	var b := _open(load("res://data/enemies/yodong_murongxi.tres") as EnemyData)
	var wall := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(200, 0))
	BossFlag.on_plant(b, wall)
	wall.killed.emit(wall)
	assert_bool(b.has_meta(PilsalPolePin.FROM)).is_false()
	BossPilsalAnswer.break_now(b)
	assert_int(_pins()).is_equal(0)
	_drop()


## 와키 군기를 영웅이 꺾으면 자리가 남고, 영웅 손이 아니면 지워진다.
func test_only_the_heros_own_break_marks_the_flag() -> void:
	var b := _waki()
	var one := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(200, 0))
	var two := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(-200, 0))
	BossFlag.on_plant(b, one)
	BossFlag.on_plant(b, two)
	one.killed.emit(one)
	assert_bool(b.has_meta(PilsalPolePin.FROM)).is_true()
	two.set_meta(BossFlag.NO_CREDIT, true)
	two.killed.emit(two)
	assert_bool(b.has_meta(PilsalPolePin.FROM)).is_false()
	_drop()


## 박힌 채 쓰러지면 옷자락이 바로 풀린다 (물러나는 몸을 따라 늘어나지 않게).
func test_dying_lets_the_robe_go() -> void:
	var b := _waki()
	b.set_meta(PilsalPolePin.FROM, Vector2(300, -80))
	BossPilsalAnswer.break_now(b)
	var pin: PilsalPolePin = null
	for c in sp.get_children():
		if c is PilsalPolePin:
			pin = c
	pin.set_process(false)
	for i in 30:
		pin.advance()
	assert_float(pin._freed).is_equal(-1.0)
	b.health.current = 0
	pin.advance()
	assert_float(pin._freed).is_greater(0.0)
	_drop()
