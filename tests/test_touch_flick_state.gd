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
	rig.m1_on()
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


func _press_gap(at: Vector2, gap: float) -> void:
	rig.touch(at, false)
	rig.t += gap
	rig.touch(at, true)


## 걷다가 떼고 30ms 만에 다시 누름 (끊김일 수도, 진짜 누름일 수도): 톡도 모으기도 그대로 된다 (astra 2차 ①).
func test_repress_right_after_walking_still_taps_and_charges() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	for hold in [false, true]:
		rig.touch(rig.AT, true)
		for i in range(1, 25):
			rig.frame(rig.AT + Vector2(3.0 * i, 0))
		_press_gap(rig.AT + Vector2(72, 0), 0.03)
		if hold:
			for i in 48:
				rig.frame(null)
			assert_bool(rig.caster.is_gesture_charging()).is_true()
			assert_vector(rig.ctrl.touch_input.get_move_vector()).is_equal(Vector2.ZERO)  # 앞 걷기 쪽으로 겨눠지지 않음
		else:
			rig.frame(null)
			var at := rig.t
			rig.touch(rig.AT + Vector2(72, 0), false)
			assert_float(rig.caster.gesture.last_tap).is_equal(at)
			rig.t += 1.0


## 튕기듯 빨리 걷다 뗀 자리를 20ms 뒤 톡: 앞 손짓의 거리로 내닫기가 되지 않는다.
func test_tap_after_a_fast_push_is_not_a_dash() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	rig.touch(rig.AT, true)
	for i in range(1, 5):
		rig.frame(rig.AT + Vector2(16.0 * i, 0))  # 64px: 70px에 못 미침
	rig.touch(rig.AT + Vector2(64, 0), false)
	rig.t += 0.02
	rig.touch(rig.AT + Vector2(74, 0), true)
	rig.t += 0.02
	rig.touch(rig.AT + Vector2(75, 0), false)
	assert_bool(rig.player.is_dashing()).is_false()
	assert_float(rig.caster.gesture.last_tap).is_equal(rig.t)


## 내닫은 바로 뒤 다시 누름도 모으기가 된다.
func test_repress_right_after_a_dash_still_charges() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	_flick(Vector2(90, 0), 0.07)
	rig.t += 0.03
	rig.touch(rig.AT + Vector2(100, 0), true)
	for i in 48:
		rig.frame(null)
	assert_bool(rig.caster.is_gesture_charging()).is_true()


## M1로 모으기를 푼 끌기(160px/50ms)를 그대로 떼도 그 움직임이 내닫기가 되지 않는다 (astra 2차 ②).
func test_release_after_a_charge_cancel_drag_is_not_a_dash() -> void:
	rig.m1_on()
	rig.touch(rig.AT, true)
	while not rig.caster.is_gesture_charging():
		rig.frame(null)
	for i in range(1, 4):
		rig.frame(rig.AT + Vector2(53.4 * i, 0))
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	rig.t += 0.01
	rig.touch(rig.AT + Vector2(160.2, 0), false)
	assert_bool(rig.player.is_dashing()).is_false()


## 0.25초 누르다 20ms 끊김: 첫 뗌은 바로 톡, 다시 닿은 것은 새 누름 — 앞 시간을 이어 받아 곧 모으기가 되지 않는다 (astra 2차 ④).
func test_cut_hold_is_a_tap_and_then_a_fresh_hold() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	rig.touch(rig.AT, true)
	for i in 15:
		rig.frame(null)
	_press_gap(rig.AT, 0.02)
	assert_float(rig.caster.gesture.last_tap).is_greater(0.0)
	for i in 12:  # 새로 0.2초 = 처음부터는 0.47초 (시작 0.35)
		rig.frame(null)
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	for i in 30:
		rig.frame(null)
	assert_bool(rig.caster.is_gesture_charging()).is_true()


## 튕기다 끊겨 이어진 내닫기: 이은 닿음의 누름이 남아 뗄 때 톡까지 나가지 않는다.
func test_bridged_flick_dashes_without_an_extra_tap() -> void:
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)
	rig.touch(rig.AT, true)
	for i in range(1, 4):
		rig.frame(rig.AT + Vector2(17.0 * i, 0))
	rig.touch(rig.AT + Vector2(51, 0), false)
	rig.t += 0.02
	rig.touch(rig.AT + Vector2(71, 0), true)
	rig.frame(rig.AT + Vector2(88, 0))
	assert_bool(rig.player.is_dashing()).is_true()
	rig.touch(rig.AT + Vector2(88, 0), false)
	assert_float(rig.caster.gesture.last_tap).is_equal(-INF)


## 아주 빠른 두 번 톡(틈 35ms)은 두 번 톡: 아주 민감에서도 둘째가 모으기로 먹히지 않는다.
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


## 봐주는 거리(28px) 안에서 1.5초 내내 떨거나 맴도는 손가락(뻑뻑한 필름)도 모으기가 된다: 미룸은 모두 합쳐 gesture_still_max까지만
## (클라우드 검토 12-23: 0.05초씩 끝없이 미뤄져 모으기도 걷기도 안 됐다).
func test_restless_finger_inside_the_slop_still_charges() -> void:
	for how in 3:
		before_test()
		rig.touch(rig.AT, true)
		var from := rig.t
		var start := 0.0
		for i in range(1, 91):
			var s := i * rig.DT
			var off := Vector2.ZERO
			match how:
				0:  # 반지름 10px로 초당 세 바퀴 넘게 맴돌기
					off = Vector2.from_angle(s * TAU * 3.5) * 10.0 - Vector2(10, 0)
				1:  # 좌우로 떨기 ±9px
					off = Vector2(sin(s * TAU * 5.0) * 9.0, 0)
				2:  # 크게 맴돌기 (봐주는 거리에 닿을 듯)
					off = Vector2.from_angle(s * TAU * 2.0) * 13.0 - Vector2(13, 0)
			rig.frame(rig.AT + off * minf(s / 0.3, 1.0))  # 처음 0.12초의 좁은 허용(14px)은 안 넘게 서서히 (넘으면 바로 걷기)
			if start == 0.0 and rig.caster.is_gesture_charging():
				start = rig.t - from
		assert_float(start).override_failure_message("손짓 %d 시작 %.2f" % [how, start]).is_between(0.34, 0.63)


## 계속 한쪽으로 미는 손가락은 그 전에 봐주는 거리를 벗어나 걷기가 된다.
func test_steady_push_leaves_the_slop_before_the_limit() -> void:
	rig.touch(rig.AT, true)
	for i in 18:
		rig.frame(null)
	for i in range(1, 16):
		rig.frame(rig.AT + Vector2(2.7 * i, 0))  # 160px/s
	assert_bool(rig.caster.is_gesture_charging()).is_false()
	assert_float(rig.ctrl.touch_input.get_move_vector().x).is_greater(0.2)
