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
	r.ctrl.arm_pause_log()  # _begin이 하는 것 (멈추기 직전)
	return f


func _in_tree_ctrl() -> void:
	r.ctrl.name = "TouchController"
	r.add_child(r.ctrl)
	r.ctrl.process_mode = Node.PROCESS_MODE_PAUSABLE  # 판에서처럼 (Main이 자식을 PAUSABLE로)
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


## 멈춤 밖의 누름, 광폭 멈춤이 켜지 않은 멈춤(고르기·설정 화면)의 누름은 적지 않는다.
func test_pause_log_only_while_armed_and_paused() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	r.ctrl.arm_pause_log()
	_paused_touch(true)  # 판이 돈다
	assert_int(r.ctrl.pause_log.size()).is_equal(0)
	r.ctrl.cancel_all()  # 화면이 닫히며 (고르기·설정)
	get_tree().paused = true
	_paused_touch(true)  # 켜지 않은 멈춤
	assert_int(r.ctrl.pause_log.size()).is_equal(0)


## 실제 입력 길 (_input, 멈춤 중에도 돈다): 광폭 멈춤이 켠 동안 화면 누름이 적힌다.
func test_pause_log_records_real_input_while_frozen() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	r.ctrl.arm_pause_log()
	get_tree().paused = true
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = AT
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame
	assert_int(r.ctrl.pause_log.size()).is_equal(1)
	get_tree().paused = false
	r.ctrl.cancel_all()


## 날며 뗀 뒤 다시 누름: 옛 모으기는 버린다 (일어나도 안 나감, 마지막 입력이 이긴다).
func test_new_press_drops_knocked_release() -> void:
	r.setup("gwanggaeto")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, false)
	r.t += 0.1
	r.touch(AT, true)
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()


## 다 모은 뒤 끌어 조준하고 뗌 (메인 12-13 '다 모았는데 공격 좌표 맞출 때 주로 풀려'): 천천히·빨리 끌어도
## 모으기는 이어지고, 뗄 때 한 번만 끈 쪽으로 나간다 (네 영웅).
func test_full_charge_aim_drag_fires_once_toward_drag() -> void:
	for id in HEROES:
		for step: float in [3.0, 60.0]:  # 천천히(180px/s) · 빨리(3600px/s, 조준 중 튕김 문턱 넘음)
			r.setup(id)
			r.ctrl.touch_input.apply(r.ctrl.move_data)  # 판에서처럼 손가락 → 이동 값 (트리 밖 틀은 _ready가 안 돌아 기본값)
			assert_bool(r.hold_to_charge()).is_true()
			while r.caster.input.charge_ratio(r.t) < 1.0:
				r.frame(null)
			var p := AT
			for i in 12:
				p += Vector2(0, step)  # 아래로 (처음 바라본 쪽 RIGHT과 다르게)
				r.frame(p)
				assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s %s 끄는 중 풀림" % [id, step]).is_true()
			for i in 3:
				r.frame(null)  # 손가락 멈춤
			assert_float(r.caster.aim.dir.dot(Vector2.DOWN)).override_failure_message("%s %s 조준" % [id, step]).is_greater(0.9)
			r.touch(p, false)
			assert_array(r.casts).override_failure_message("%s %s" % [id, step]).is_equal([SkillCaster.Slot.CHARGE])
			assert_float(r.caster.last_charge).is_equal_approx(1.0, 0.001)
			r.player.free()
			r.caster.free()


## 조준하다 적장 벌주기에 날아감 → 날면서 뗌: 일어나며 나가는 모으기는 뗄 때 겨눈 쪽 그대로.
func test_knocked_while_aiming_keeps_aim() -> void:
	r.setup("yi_sun_sin")
	assert_bool(r.hold_to_charge()).is_true()
	var p := AT
	for i in 10:
		p += Vector2(0, 4)
		r.frame(p)
	assert_float(r.caster.aim.dir.dot(Vector2.DOWN)).is_greater(0.9)
	var dirs: Array = []
	r.caster.skill_started.connect(func(_s: SkillCaster.Slot, _d: SkillDef) -> void: dirs.append(r.caster.aim.aim_dir()))
	_knock()
	r.player.facing = Vector2.LEFT  # 날며 몸이 돈다
	r.touch(p, false)
	for i in 3:
		r.frame(null)
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])
	assert_float((dirs[0] as Vector2).dot(Vector2.DOWN)).is_greater(0.9)


## 실제 입력 길 끝까지: 모으는 중 광폭 멈춤 → 멈춘 동안 화면에서 손 뗌(Input) → 풀림. TouchController는 멈춘 동안 못 받고
## 풀릴 때 기록으로 한 번만 받는다 (두 번 나가지 않음, 검토 09ab2ea5).
func test_frozen_real_release_fires_once() -> void:
	r.setup("sejong")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	get_tree().paused = true
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = AT
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame
	assert_array(r.casts).is_empty()  # 멈춘 동안 TouchController는 받지 않았다
	assert_bool(r.caster.is_gesture_charging()).is_true()
	f.finish()
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])
	for i in 3:
		r.frame(null)
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])


## 광폭 멈춤이 풀리지 않고 사라짐(판 다시 시작): 적기를 끈다.
func test_freeze_exit_without_finish_disarms_log() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	assert_bool(r.ctrl.pause_log.armed()).is_true()
	f.queue_free()
	await get_tree().process_frame
	assert_bool(is_instance_valid(f)).is_false()
	assert_bool(r.ctrl.pause_log.armed()).is_false()
	assert_bool(r.caster.is_gesture_charging()).is_true()  # 쥔 모으기는 그대로


## 멈춘 동안 기기가 터치를 취소함(가장자리 등): 풀린 뒤 취소 기다림(cancel_release_wait)을 거쳐 한 번만 나간다.
func test_canceled_touch_during_freeze_fires_once_after_wait() -> void:
	r.setup("gwanggaeto")
	_in_tree_ctrl()
	assert_bool(r.hold_to_charge()).is_true()
	var f := _freeze()
	get_tree().paused = true
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = AT
	e.pressed = false
	e.canceled = true
	r.ctrl.pause_log.note(e, r.t)
	f.finish()
	assert_array(r.casts).is_empty()  # 아직 기다림
	for i in 20:
		r.frame(null)
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])


## 기록이 가득 차도 마지막 뗌은 남는다 (오래된 것부터 버림).
func test_full_log_keeps_the_last_release() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	r.ctrl.arm_pause_log()
	get_tree().paused = true
	for i in PauseTouchLog.MAX_EVENTS + 5:
		_paused_touch(i % 2 == 0)
	_paused_touch(false)
	var got: Array = r.ctrl.pause_log.take()
	assert_int(got.size()).is_equal(PauseTouchLog.MAX_EVENTS)
	assert_bool((got[-1][0] as InputEventScreenTouch).pressed).is_false()


## 날다 죽음: 일어나도(쓰러짐이 끝나도) 안 나간다.
func test_knocked_release_dropped_on_death() -> void:
	r.setup("sejong")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, false)
	r.player.health.kill()
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()


## 쿨타임 중 모아 날면서 뗌: 서서 뗀 것과 같게 안 나가고(그때 판단), 일어나는 사이 쿨이 끝나도 늦게 나가지 않는다.
## 쿨이 없을 때 뗐으면 일어날 때 쿨을 다시 묻지 않는다 (나는 동안 쿨이 새로 걸릴 길이 없다).
func test_knocked_release_cooldown_judged_at_release() -> void:
	r.setup("shin_saimdang")
	assert_bool(r.hold_to_charge()).is_true()
	r.caster._cd[SkillCaster.Slot.CHARGE] = 0.05
	_knock()
	r.touch(AT, false)
	for i in 10:
		r.frame(null)  # 쿨이 끝난다
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()


## 멈춘 동안 이동 손가락을 뗌: 풀릴 때 옛 시각으로 넣어도 튕김(내닫기)으로 읽히지 않는다.
func test_frozen_move_release_is_not_a_flick() -> void:
	r.setup("yi_sun_sin")
	_in_tree_ctrl()
	r.ctrl.touch_input.apply(r.ctrl.move_data)
	r.touch(AT, true)
	var p := AT
	for i in 30:
		p += Vector2(4, 0)  # 천천히 걷는 엄지
		r.frame(p)
	assert_bool(r.caster.is_gesture_charging()).is_false()
	var f := _freeze()
	get_tree().paused = true
	r.t += 0.6
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p + Vector2(200, 0)  # 멈춘 동안 멀리 옮겨 뗌
	e.pressed = false
	r.ctrl.pause_log.note(e, r.t)
	f.finish()
	assert_float(r.ctrl.last_flick_time).is_equal(-INF)
	assert_array(r.casts).is_empty()
	assert_int(r.ctrl.touch_input.get_move_index()).is_equal(-1)

