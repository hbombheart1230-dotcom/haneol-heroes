extends StormShadowWorld
## 칼바람 도중 떠남의 손짓 판정: 모으던 손가락·쥔 스틱·탭·다음 모으기 조준은 떠남이 아니고, 새 끌기·튕기기만 떠남이다 (TouchController 그대로).


# --- 3. 모으던 손가락은 떠남이 아니다 ---

## 손짓으로 모으고 조준을 끌어 돌린 채 뗌 → 발동. 반환: 발동했는지.
func _gesture_cast() -> bool:
	_touch(0, AT, true)
	_ticks(100)
	assert_bool(caster.is_charging()).is_true()
	for i in 10:
		_drag(0, AT + Vector2(12 * i, 0))
		_tick()
	assert_float(player.move_input.length()).is_greater(0.5)  # 조준 끌기가 이동 입력에 남아 있다
	_touch(0, AT + Vector2(108, 0), false)
	return player.stand_left > 0.5


func test_charging_finger_does_not_free_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_seconds(_storm().cut_total(1.0) - 0.05)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


## 시전 순간 낡은 이동 입력이 몇 틱 더 남아도 (기술 틱이 터치 틱보다 먼저) 떠남이 아니다.
func test_stick_held_through_the_cast_does_not_count_until_let_go() -> void:
	player.set_move_input(Vector2.RIGHT)
	_cast()
	_ticks(20, Vector2.RIGHT)
	assert_bool(_planted()).is_true()
	_ticks(2, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)


func test_taps_and_small_wobble_do_not_free_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	for k in 3:
		_touch(0, AT, true)
		_tick()
		_drag(0, AT + Vector2(6, 4))
		_ticks(3)
		_touch(0, AT + Vector2(6, 4), false)
		_ticks(3)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


func test_new_finger_drag_frees_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	_touch(0, AT, true)
	for i in 8:
		_tick()
		_drag(0, AT + Vector2(-9 * (i + 1), 0))
	_ticks(2)
	assert_float(player.stand_left).is_equal(0.0)
	assert_float(player.walk_velocity().x).is_less(0.0)
	assert_int(_slashing().size()).is_equal(1)


func test_new_flick_dashes_out() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	_touch(0, AT, true)
	_tick()
	_drag(0, AT + Vector2(50, 0))
	_tick()
	_drag(0, AT + Vector2(130, 0))
	assert_bool(player.is_dashing()).is_true()
	assert_float(player.stand_left).is_equal(0.0)
	assert_int(_slashing().size()).is_equal(1)


## 칼질 중 다시 꾹 눌러 모으는 끌기는 조준이지 걷기가 아니다.
func test_aiming_the_next_charge_does_not_free_the_hero() -> void:
	_cast()
	_ticks(2, Vector2.ZERO)
	assert_bool(caster.on_press(5, now)).is_true()
	_ticks(20, Vector2.ZERO)
	assert_bool(caster.is_charging()).is_true()
	_ticks(10, Vector2.LEFT)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)
