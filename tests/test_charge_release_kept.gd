extends GdUnitTestSuite
## 4번 기 모으기: 모았는데 안 터지던 경우 (사용자 12-13 "모았는데 안터지는 경우가 있어").
## 1) 날아감·쓰러짐(우두머리 강타·잡기) 중 손을 떼면 기술이 없이 모으기만 사라졌다 (고리는 그동안 그대로 보임)
##    → 일어나는 순간 뗀 만큼 낸다.
## 2) 광폭 멈춤(FrenzyFreeze)이 풀리며 손 입력을 모두 지워, 쥐고 있던 모으기가 사라지고 멈춘 동안 뗀 손도 놓쳤다
##    → 멈춘 동안 온 누름·뗌을 적어 두었다가 풀릴 때 차례로 넣는다.
## 틀은 charge_cancel_rig.gd.

const Rig := preload("res://tests/charge_cancel_rig.gd")
const HEROES := Rig.HEROES
const AT := Rig.AT

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	get_tree().paused = false
	if is_instance_valid(r):
		r.free()


func _knock() -> void:
	r.player.knock.start(HeroKnockData.Knock.FLY, Vector2.LEFT, HeroKnockData.new())


## 날아가는 동안 뗌: 그때는 기술이 없고, 일어나는 순간 뗀 만큼의 모으기가 나간다 (네 영웅).
func test_release_while_knocked_fires_on_stand_up() -> void:
	for id in HEROES:
		r.setup(id)
		assert_bool(r.hold_to_charge()).override_failure_message(id).is_true()
		_knock()
		r.touch(AT, false)
		r.tick()
		assert_array(r.casts).override_failure_message(id + ": 나는 동안은 기술 없음").is_empty()
		r.player.knock.stop()
		r.tick()
		assert_array(r.casts).override_failure_message(id + ": 일어나며 모으기").contains([SkillCaster.Slot.CHARGE])
		assert_float(r.caster.last_charge).override_failure_message(id).is_greater(0.0)
		r.player.free()
		r.caster.free()


## 날다가 손을 뗀 뒤 다른 길로 입력이 지워지면(구역 넘기·고르기 화면 cancel_all) 일어나도 안 나간다.
func test_knocked_release_dropped_by_cancel() -> void:
	r.setup("yi_sun_sin")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, false)
	r.ctrl.cancel_all()
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()


func _freeze() -> FrenzyFreeze:
	var f := FrenzyFreeze.new()
	f.data = BossFrenzyData.new()
	add_child(f)
	f.set_process(false)
	return f


func _in_tree_ctrl() -> void:
	r.ctrl.name = "TouchController"
	r.add_child(r.ctrl)
	r.ctrl.set_physics_process(false)


func _paused_touch(pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = AT
	e.pressed = pressed
	r.ctrl.pause_log.note(e, r.t)


## 광폭 멈춤 동안 손을 뗌: 풀리는 순간 그 뗌이 들어가 모으기가 나간다.
func test_release_during_frenzy_freeze_fires_on_resume() -> void:
	r.setup("gwanggaeto")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	get_tree().paused = true
	r.t += 0.3
	_paused_touch(false)
	r.t += 0.5
	f.finish()
	assert_bool(get_tree().paused).is_false()
	assert_array(r.casts).contains([SkillCaster.Slot.CHARGE])


## 광폭 멈춤 내내 쥐고 있음: 풀린 뒤에도 모으는 중이고, 떼면 나간다.
func test_held_charge_survives_frenzy_freeze() -> void:
	r.setup("sejong")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	get_tree().paused = true
	r.t += 0.8
	f.finish()
	assert_bool(r.caster.is_gesture_charging()).is_true()
	r.tick()
	r.touch(AT, false)
	assert_array(r.casts).contains([SkillCaster.Slot.CHARGE])


## 멈춘 동안 떼고 다시 누름: 뗌은 나가고 새 누름은 새 손가락으로 (모으기 처음부터).
func test_release_and_repress_during_freeze() -> void:
	r.setup("shin_saimdang")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	get_tree().paused = true
	r.t += 0.2
	_paused_touch(false)
	r.t += 0.2
	_paused_touch(true)
	f.finish()
	assert_array(r.casts).contains([SkillCaster.Slot.CHARGE])
	assert_int(r.ctrl.touch_input.get_move_index()).is_equal(0)  # 새 누름을 손가락으로 잡았다
	assert_bool(r.caster.is_gesture_charging()).is_false()


## 멈춤 밖의 누름은 적지 않는다 (판이 돌 때는 TouchController가 직접 받는다).
func test_pause_log_only_while_paused() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	_paused_touch(true)
	assert_int(r.ctrl.pause_log.size()).is_equal(0)
