extends GdUnitTestSuite
## 나가지 않은 튕김이 다음 판정을 바꾸지 않는다 (12-23 손맛 연구): 충전 없는 내닫기, 모으는 중 빠른 조준, 모으기를 푼 멀리 끌기(M1).

const Rig := preload("res://tests/charge_cancel_rig.gd")

var rig: Rig


func before_test() -> void:
	rig = auto_free(Rig.new())
	add_child(rig)
	rig.setup("yi_sun_sin")


func _flick(by: Vector2, seconds: float) -> void:
	rig.touch(rig.AT, true)
	for i in range(1, 5):
		rig.t += seconds / 5.0
		var e := InputEventScreenDrag.new()
		e.position = rig.AT + by * i / 5.0
		rig.ctrl.handle_event(e, rig.t)
	rig.t += seconds / 5.0
	rig.touch(rig.AT + by, false)


## 충전 0에서 막힌 튕김 → 0.3초 뒤 다시 잡아 46px/60ms 밀기는 내닫기가 아니다 (예전엔 '다시 튕기기' 45px 기준이 열려 내달았다).
func test_refused_dash_does_not_open_the_easy_chain() -> void:
	rig.player.dash.charges = 0
	_flick(Vector2(90, 0), 0.07)
	assert_bool(rig.player.is_dashing()).is_false()
	rig.player.dash.charges = 2
	rig.t += 0.3
	_flick(Vector2(47, 0), 0.06)
	assert_bool(rig.player.is_dashing()).is_false()


## 나간 내닫기 뒤의 다시 튕기기는 그대로 쉽다.
func test_successful_dash_still_opens_the_easy_chain() -> void:
	_flick(Vector2(90, 0), 0.07)
	assert_int(rig.player.dash.charges).is_equal(rig.player.dash.max_charges - 1)
	rig.t += 0.3
	_flick(Vector2(50, 0), 0.06)
	assert_int(rig.player.dash.charges).is_equal(rig.player.dash.max_charges - 2)


## 막힌 튕김은 앵커를 옮기지 않는다: 손을 댄 채면 민 쪽으로 걷는다.
func test_refused_dash_keeps_walking_that_way() -> void:
	rig.player.dash.charges = 0
	rig.touch(rig.AT, true)
	for i in range(1, 6):
		rig.frame(rig.AT + Vector2(20.0 * i, 0))
	assert_float(rig.ctrl.touch_input.get_move_vector().x).is_greater(0.9)


## 모으는 중 휙 겨눈 뒤 손가락이 조금 되돌아와도 조준은 그대로 (예전엔 버린 튕김이 앵커를 손가락 자리로 옮겨 조준이 뒤집혔다).
func test_fast_aim_while_charging_keeps_the_aim_anchor() -> void:
	assert_bool(rig.hold_to_charge()).is_true()
	for i in range(1, 4):
		rig.frame(rig.AT + Vector2(60.0 * i, 0))
	rig.frame(rig.AT + Vector2(160, 0))
	assert_float(rig.ctrl.touch_input.get_move_vector().x).is_greater(0.5)
	assert_bool(rig.caster.is_gesture_charging()).is_true()


## 첫 마디 전 멀리 끌기(M1)는 모으기를 풀고 걷기일 뿐, 그 끌기가 내닫기까지 되지는 않는다. 풀린 뒤 새로 튕기면 내닫는다.
func test_far_drag_before_first_mark_cancels_without_a_dash() -> void:
	rig.touch(rig.AT, true)
	while not rig.caster.is_gesture_charging():
		rig.frame(null)
	for i in range(1, 6):
		rig.frame(rig.AT + Vector2(22.0 * i, 0))
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	assert_bool(rig.player.is_dashing()).is_false()
	assert_float(rig.ctrl.touch_input.get_move_vector().x).is_greater(0.9)
	for i in 20:
		rig.frame(null)
	for i in range(1, 7):
		rig.frame(rig.AT + Vector2(110, -40.0 * i))
	assert_bool(rig.player.is_dashing()).is_true()


## 쉬었다(0.3초) 튕기는 도중에 모으기 시작 시간(0.35초)이 지나도 모으기로 잡히지 않고 내닫는다.
func test_flick_across_the_charge_start_still_dashes() -> void:
	rig.touch(rig.AT, true)
	for i in 19:
		rig.frame(null)
	for i in range(1, 7):  # 0.1초에 84px, 봐주는 거리(28px) 안에서 시작 시간을 지난다
		rig.frame(rig.AT + Vector2(14.0 * i, 0))
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	assert_bool(rig.player.is_dashing()).is_true()


## 천천히 밀기 시작한 손가락(200px/s)은 모으기가 아니라 걷기.
func test_slow_push_becomes_walking_not_a_charge() -> void:
	rig.touch(rig.AT, true)
	for i in 16:
		rig.frame(null)
	for i in range(1, 15):
		rig.frame(rig.AT + Vector2(3.4 * i, 0))
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	assert_float(rig.ctrl.touch_input.get_move_vector().x).is_greater(0.4)


## 제자리 떨림(±2px)과 아주 느린 밀림은 모으기 시작을 미루지 않는다.
func test_tremble_does_not_delay_the_charge() -> void:
	rig.touch(rig.AT, true)
	var start := 0.0
	for i in 40:
		rig.frame(rig.AT + Vector2(2.0 if i % 2 == 0 else -2.0, i * 0.3))
		if start == 0.0 and rig.caster.is_gesture_charging():
			start = rig.t
	assert_float(start).is_between(0.34, 0.375)


## 톡 → 튕겨 떼기 → 30ms 만에 다시 닿음(끊김): 앞선 톡의 누른 시각을 잇지 않는다 (곧바로 모으기가 되지 않음).
func test_bridge_after_a_flick_does_not_reuse_an_old_tap() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	rig.touch(rig.AT, true)
	rig.t += 0.06
	rig.touch(rig.AT, false)
	rig.t += 0.5
	_flick(Vector2(90, 0), 0.07)
	rig.t += 0.03
	rig.touch(rig.AT + Vector2(100, 0), true)
	assert_bool(rig.ctrl.touch_input.bridged).is_true()
	rig.tick()
	assert_bool(rig.caster.is_gesture_charging()).is_false()


## 누르고 있다가 30ms 끊겨도 처음 누른 때부터 이어 세어 모으기가 제때 시작한다.
func test_hold_across_a_contact_gap_charges_on_time() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	rig.touch(rig.AT, true)
	for i in 12:
		rig.frame(null)
	rig.touch(rig.AT, false)
	rig.t += 0.03
	rig.touch(rig.AT + Vector2(3, 2), true)
	for i in 9:  # 처음부터 0.38초
		rig.frame(null)
	assert_bool(rig.caster.is_gesture_charging()).is_true()


## 아주 빠른 두 번 톡(틈 35ms)은 이어졌더라도 두 번 톡: 아주 민감에서도 둘째가 모으기로 먹히지 않는다.
func test_very_fast_double_tap_stays_two_taps() -> void:
	InputSensitivity.unpin()
	GameSettings.charge_start = 3
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	var taps := 0
	for i in 2:
		rig.touch(rig.AT, true)
		for k in 5:
			rig.frame(null)
		assert_bool(rig.caster.is_gesture_charging()).is_false()
		rig.touch(rig.AT, false)
		taps += int(rig.caster.gesture.last_tap == rig.t)
		rig.t += 0.035
	InputSensitivity.pin_normal()
	assert_int(taps).is_equal(2)
