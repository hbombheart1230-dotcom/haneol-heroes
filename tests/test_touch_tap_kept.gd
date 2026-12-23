extends GdUnitTestSuite
## 판정 중인 톡은 튕김에 먹히지 않는다 (12-23 클라우드 검토): 걷다 떼고·내닫고 난 뒤 다시 누른 손가락이 톡의 흔들림 허용 안에 있는 동안은
## 어떤 틈·빠르기·느린 프레임에서도 늘 톡이다. 잃은 톡은 덤 톡보다 나쁘다.

const Rig := preload("res://tests/charge_cancel_rig.gd")

var rig: Rig


func before_test() -> void:
	rig = auto_free(Rig.new())
	add_child(rig)
	rig.setup("yi_sun_sin")
	InputSensitivity.unpin()
	GameSettings.dash_sense = 3  # 아주 민감: 가장 짧은 내닫기
	rig.ctrl.touch_input.apply(rig.ctrl.move_data)


func after_test() -> void:
	InputSensitivity.pin_normal()


func _drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	rig.ctrl.handle_event(e, rig.t)


## 앞 손짓: 0 = 걷기, 1 = 빠른 밀기 (튕김 직전), 2 = 내닫기. 끝 자리.
func _before(kind: int) -> Vector2:
	rig.t += 2.0
	rig.ctrl.note_frame(-INF)
	rig.player.dash.charges = rig.player.dash.max_charges
	rig.touch(rig.AT, true)
	var step: float = [3.0, 14.0, 25.0][kind]
	for i in range(1, [25, 4, 5][kind]):
		rig.t += rig.DT
		_drag(rig.AT + Vector2(step * i, 0))
	var end := rig.AT + Vector2(step * ([25, 4, 5][kind] - 1), 0)
	rig.touch(end, false)
	return end


## 다시 누른 뒤 move px 움직이고 hold초에 뗀다. slow = 뗌이 든 프레임 길이(초, 0 = 보통).
func test_a_press_still_being_judged_is_always_a_tap() -> void:
	var lost: Array = []
	for kind in 3:
		for gap: float in [0.01, 0.025, 0.04, 0.08, 0.2]:
			for hold: float in [0.03, 0.06, 0.1, 0.14, 0.16]:
				for move: float in [0.0, 8.0, 13.0, 20.0, 27.0]:
					for slow: float in [0.0, 0.1]:
						var at := _before(kind)
						rig.t += gap
						rig.touch(at, true)
						var n := maxi(roundi(hold / rig.DT), 1)
						for i in range(1, n + 1):
							rig.t += hold / n
							if i < n:
								_drag(at + Vector2(move * i / n, 0))
						if slow > 0.0:
							rig.ctrl.note_frame(rig.t - slow)
						_drag(at + Vector2(move, 0))
						var judging := SkillGesture.pending(rig.caster, 0)
						var before := rig.caster.gesture.last_tap
						rig.touch(at + Vector2(move, 0), false)
						if judging and rig.caster.gesture.last_tap == before:
							lost.append([kind, gap, hold, move, slow])
						rig.ctrl.note_frame(-INF)
						if move <= 13.0 and not judging:
							lost.append(["판정이 사라짐", kind, gap, hold, move, slow])
	assert_array(lost).is_empty()
