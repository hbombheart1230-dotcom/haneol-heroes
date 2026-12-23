extends GdUnitTestSuite
## 모으며 조준하다 저절로 풀림 (사용자 7ce32eb S20: 순신 "기술을 누르고 각도를 돌리다가 취소되는 오류가 간간이",
## "그냥 돌리다가 180도가 넘었을 때쯤, 맞은 건 없었다", 세종 "기 모으기 기술이 취소가 많이 된다"). 네 영웅 모두.
## 한 손 제스처: 제자리 꾹 → 모으기, 끌면 조준만, 놓으면 발동, 끄는 중 세게 튕기면 모으기 버리고 내닫기 (6844d02 결정).
## 원인: 모으는 동안 손가락은 멈춰 있어 튕기기 판정이 "멈췄다 튕김" 쉬운 기준(70px·700px/s)을 썼다. 조준을 반대쪽으로
## 넘기는 손짓(누른 자리를 가로지름)은 짧고 빨라 내닫기로 읽혀 모으기가 버려졌다. 조준 각도 계산은 없다 (벡터라 ±180° 감김 없음).
## 고침: 모으는 중 튕김은 이동 중 기준(140px·1600px/s·급가속) + 누른 자리에서 바깥으로 멀어질 때만 (TouchMoveInput.charge_*).

const Rig := preload("res://tests/charge_cancel_rig.gd")
const HEROES := Rig.HEROES
const DT := Rig.DT
const AT := Rig.AT

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	if is_instance_valid(r):
		r.free()


func _hold_to_charge() -> void:
	assert_bool(r.hold_to_charge()).is_true()


func _still_charging(id: String, what: String) -> void:
	assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s: charge dropped (%s)" % [id, what]).is_true()
	assert_bool(r.player.is_dashing()).override_failure_message("%s: dashed (%s)" % [id, what]).is_false()


## 멈춰 모으다가 오른쪽으로 휙 100px (0.1초, ~1000px/s): 조준만 바뀌고 모으기는 이어진다, 놓으면 발동.
func test_quick_aim_swipe_keeps_the_charge() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		for i in 6:
			r.frame(AT + Vector2(100.0 * (i + 1) / 6.0, 0))
		for i in 3:
			r.frame(AT + Vector2(100, 0))
		_still_charging(id, "quick swipe")
		assert_float(r.caster.aim.aim_dir().angle_to(Vector2.RIGHT)).is_equal_approx(0.0, 0.05)
		r.touch(AT + Vector2(100, 0), false)
		assert_array(r.casts).override_failure_message("%s: no charge cast" % id).contains([SkillCaster.Slot.CHARGE])


## 아래로 조준해 잠깐 멈췄다가 반대쪽(위)으로 휙 넘기기 (180° 넘김, ~1200px/s): 모으기 그대로, 조준은 위.
func test_flip_aim_to_the_other_side_keeps_the_charge() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		for i in 10:
			r.frame(AT + Vector2(0, 8.0 * (i + 1)))
		for i in 9:  # 0.15초 멈춤
			r.frame(AT + Vector2(0, 80))
		for i in 8:  # 160px을 0.13초에
			r.frame(AT + Vector2(-2, 80 - 20.0 * (i + 1)))
		for i in 3:
			r.frame(AT + Vector2(-2, -80))
		_still_charging(id, "flip")
		assert_float(r.caster.aim.aim_dir().y).is_less(-0.9)


## 오른쪽에 조준해 멈췄다가 반지름 100px 둘레로 0.15초 만에 반 바퀴 (빠른 돌리기: 예전 기준이면 1700px/s 튕김).
func test_fast_half_turn_keeps_the_charge() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		for i in 8:
			r.frame(AT + Vector2(12.5 * (i + 1), 0))
		for i in 9:
			r.frame(AT + Vector2(100, 0))
		for i in 9:
			r.frame(AT + Vector2.from_angle(PI * (i + 1) / 9.0) * 100.0)
		_still_charging(id, "fast half turn")
		assert_float(r.caster.aim.aim_dir().x).is_less(-0.9)


## 앵커 둘레를 반지름 80px로 0.4초에 한 바퀴 (각도가 ±180°를 지난다): 내내 모으는 중, 조준이 손가락을 따라간다.
func test_circling_the_aim_keeps_the_charge() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		for i in 8:
			r.frame(AT + Vector2(10.0 * (i + 1), 0))
		var n := 24
		for i in n + 1:
			var a := TAU * i / n
			r.frame(AT + Vector2.from_angle(a) * 80.0)
			_still_charging(id, "circle at %d°" % roundi(rad_to_deg(a)))
			assert_float(r.caster.aim.aim_dir().angle_to(Vector2.from_angle(a))).is_equal_approx(0.0, 0.3)


## 세게 바깥으로 튕겨도 (멈춘 자리에서 200px을 0.08초 = 엄지가 미끄러짐) 기본은 모으기 그대로, 조준만 그쪽 (사용자 2026-11-30, 시험판 5 광개토).
func test_hard_outward_flick_keeps_the_charge_by_default() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		for i in 5:
			r.frame(AT + Vector2(40.0 * (i + 1), 0))
		for i in 300:  # 그대로 5초
			r.frame(AT + Vector2(200, sin(i * 0.5) * 2.0))
		_still_charging(id, "slip")
		assert_float(r.caster.aim.aim_dir().x).is_greater(0.9)
		r.touch(AT + Vector2(200, 0), false)
		assert_array(r.casts).override_failure_message("%s: no charge cast" % id).contains([SkillCaster.Slot.CHARGE])


## 사용자 결정 11-30: 터치 취소 = 손 떼기. 기기가 터치를 취소로 보내도 (가장자리로 미끄러짐) 모은 기술은 잠깐 뒤 손 떼기처럼
## 정확히 한 번 나가고, 내닫지 않으며, 같은 취소가 한 번 더 와도 늘지 않는다.
func test_canceled_touch_is_release_by_user_decision_1130() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		r.frame(AT + Vector2(60, 0))
		r.cancel_touch(AT + Vector2(60, 0))
		assert_array(r.casts).is_empty()  # 바로는 아님: 앱 전환 취소인지 잠깐 본다
		for i in 4:
			r.frame(null)
		r.cancel_touch(AT + Vector2(60, 0))  # 기다리는 중 같은 취소가 또 옴: 기다림 그대로 (다시 시작하지 않는다)
		assert_array(r.casts).is_empty()
		for i in 7:  # 첫 취소 뒤 11프레임 (0.15초 = 9~10프레임에 나감). 다시 시작했다면 4 + 9 = 13프레임 전엔 안 나간다
			r.frame(null)
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s: wait restarted %s" % [id, r.casts]).is_equal(1)
		for i in 8:
			r.frame(null)
		r.cancel_touch(AT + Vector2(60, 0))  # 끝난 뒤에 또 와도
		for i in 15:
			r.frame(null)
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s casts %s" % [id, r.casts]).is_equal(1)
		assert_int(r.casts.size()).override_failure_message("%s casts %s" % [id, r.casts]).is_equal(1)
		assert_bool(r.player.is_dashing()).override_failure_message("%s: dashed" % id).is_false()
		assert_bool(r.caster.is_gesture_charging()).is_false()


## 앱 전환으로 포커스를 잃을 때 오는 취소는 모은 것을 조용히 버린다 — 취소가 포커스 알림보다 먼저 와도, 나중에 와도.
func test_focus_loss_cancel_drops_the_charge_in_either_order() -> void:
	for first_cancel in [true, false]:
		for id in HEROES:
			r.setup(id)
			_hold_to_charge()
			if first_cancel:
				r.cancel_touch(AT)
				r.frame(null)
				r.ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			else:
				r.ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				r.cancel_touch(AT)
			for i in 20:
				r.frame(null)
			assert_array(r.casts).override_failure_message("%s cancel_first=%s: cast on focus loss" % [id, first_cancel]).is_empty()
			assert_bool(r.caster.is_gesture_charging()).is_false()
			r.ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)  # 돌아오면 다시 평소대로
			_hold_to_charge()
			r.cancel_touch(AT)
			for i in 15:
				r.frame(null)
			assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).is_equal(1)


## 기다리는 동안 그 손가락의 진짜 손 뗌은 삼키지 않고 바로 한 번만 낸다 (타이머가 끝나도 더 나가지 않음, Codex 541a9e29).
func test_real_release_during_the_wait_casts_once_now() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		r.cancel_touch(AT)
		r.frame(null)
		r.touch(AT, false)  # 0.15초 안 진짜 손 뗌
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message(id).is_equal(1)
		for i in 20:
			r.frame(null)
		assert_int(r.casts.size()).override_failure_message("%s casts %s" % [id, r.casts]).is_equal(1)


## 기다리는 동안 새로 누르면 모은 기술은 그 순간 손 떼기처럼 한 번 나간다 (터치 취소 = 손 떼기, 사용자 11-30; 12-23 바꿈: 예전 시험은
## '버린다'였는데 모은 기술이 통째로 사라졌다). 옛 타이머는 끝나므로 새 누름을 풀지 않고, 새 누름은 새로 모은다.
func test_new_press_during_the_wait_fires_the_old_release_now() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		r.cancel_touch(AT)
		for i in 6:  # 0.1초
			r.frame(null)
		assert_array(r.casts).is_empty()
		r.touch(AT, true)  # 같은 index로 새 누름
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message(id).is_equal(1)
		for i in 60:  # 모으기 시작 + 첫 마디 (12-08)
			r.frame(null)
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s: old wait fired again" % id).is_equal(1)
		assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s: new press should charge" % id).is_true()


## 앱 전환이 낀 취소는 새 누름에도 나가지 않는다: 기다림(0.15초) 안에 포커스를 잃었다 돌아와도, 알림·취소·멈춤이 어느 차례로 와도.
func test_press_after_an_app_switch_never_fires_the_dropped_charge() -> void:
	var out := Node.NOTIFICATION_APPLICATION_FOCUS_OUT
	var back := Node.NOTIFICATION_APPLICATION_FOCUS_IN
	var pause := Node.NOTIFICATION_APPLICATION_PAUSED
	var resume := Node.NOTIFICATION_APPLICATION_RESUMED
	var cancel := 0
	for order: Array in [[cancel, out, back], [out, cancel, back], [out, back, cancel], [cancel, pause, resume], [pause, cancel, resume],
			[cancel, out, pause, resume, back], [cancel, out]]:
		for id in HEROES:
			r.setup(id)
			_hold_to_charge()
			for what: int in order:
				if what == cancel:
					r.cancel_touch(AT)
				else:
					r.ctrl._notification(what)
				r.frame(null)
			r.touch(AT, true)
			assert_array(r.casts).override_failure_message("%s %s" % [id, order]).is_empty()
			for i in 15:  # 옛 타이머도 남지 않는다 (새 누름은 아직 첫 마디 전)
				r.frame(null)
			assert_array(r.casts).override_failure_message("%s %s: 늦게" % [id, order]).is_empty()


## 예전 결정(2026-11-24)으로 되돌리는 값 charge_flick_dashes = true: 세게 튕기면 모으기를 버리고 내닫는다.
func test_hard_outward_flick_cancels_into_a_dash_when_switched_on() -> void:
	for id in HEROES:
		r.setup(id)
		r.old_rule()
		_hold_to_charge()
		for i in 5:
			r.frame(AT + Vector2(40.0 * (i + 1), 0))
		assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s: from hold" % id).is_false()
		assert_bool(r.player.is_dashing()).override_failure_message("%s: from hold" % id).is_true()
	for id in HEROES:
		r.setup(id)
		r.old_rule()
		_hold_to_charge()
		for i in 10:
			r.frame(AT + Vector2(0, -8.0 * (i + 1)))
		for i in 9:
			r.frame(AT + Vector2(0, -80))
		for i in 5:
			r.frame(AT + Vector2(0, -80 - 45.0 * (i + 1)))
		assert_bool(r.player.is_dashing()).override_failure_message("%s: after aiming" % id).is_true()


## 기술 단추로 모으는 중 이동 손가락으로 조준 (독립 검토 ③): 같은 엄한 기준 — 조준 휙은 모으기 유지, 세게 바깥으로 튕기면 취소 + 내닫기.
func test_button_charge_uses_the_same_aim_rule() -> void:
	for id in HEROES:
		r.setup(id)
		r.ctrl.skill_button_enabled = true
		var bc := r.ctrl.skill_button_center()
		var e := InputEventScreenTouch.new()
		e.index = 1
		e.position = bc
		e.pressed = true
		r.ctrl.handle_event(e, r.t)
		r.touch(AT, true)
		for i in 30:
			r.t += DT
			r.tick()
		assert_bool(r.caster.is_charging()).override_failure_message(id + " button charge").is_true()
		for i in 6:
			r.frame(AT + Vector2(100.0 * (i + 1) / 6.0, 0))
		assert_bool(r.caster.is_charging()).override_failure_message(id + ": aim swipe dropped the button charge").is_true()
		assert_bool(r.player.is_dashing()).is_false()
		for i in 5:
			r.frame(AT + Vector2(100.0 + 45.0 * (i + 1), 0))
		assert_bool(r.player.is_dashing()).override_failure_message(id + ": hard flick").is_true()
		assert_bool(r.caster.is_charging()).is_false()
