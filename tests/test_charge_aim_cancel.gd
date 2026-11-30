extends GdUnitTestSuite
## 모으며 조준하다 저절로 풀림 (사용자 7ce32eb S20: 순신 "기술을 누르고 각도를 돌리다가 취소되는 오류가 간간이",
## "그냥 돌리다가 180도가 넘었을 때쯤, 맞은 건 없었다", 세종 "기 모으기 기술이 취소가 많이 된다"). 네 영웅 모두.
## 한 손 제스처: 제자리 꾹 → 모으기, 끌면 조준만, 놓으면 발동, 끄는 중 세게 튕기면 모으기 버리고 내닫기 (6844d02 결정).
## 원인: 모으는 동안 손가락은 멈춰 있어 튕기기 판정이 "멈췄다 튕김" 쉬운 기준(70px·700px/s)을 썼다. 조준을 반대쪽으로
## 넘기는 손짓(누른 자리를 가로지름)은 짧고 빨라 내닫기로 읽혀 모으기가 버려졌다. 조준 각도 계산은 없다 (벡터라 ±180° 감김 없음).
## 고침: 모으는 중 튕김은 이동 중 기준(140px·1600px/s·급가속) + 누른 자리에서 바깥으로 멀어질 때만 (TouchMoveInput.charge_*).

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var casts: Array = []
var t := 0.0


func _setup(id: String) -> void:
	casts = []
	t = 0.0
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.set_physics_process(false)
	player.facing = Vector2.RIGHT
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is Projectile:
			remove_child(c)
			c.free()


func _touch(p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, t)


func _tick() -> void:
	caster.tick(DT, t)
	ctrl._physics_process(DT)
	ChargeView.tick(caster, DT)


## 한 프레임: 손가락을 p로 (60Hz 터치 샘플) + 물리 한 번 (조준 따라가기).
func _frame(p: Variant) -> void:
	t += DT
	if p != null:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = p
		ctrl.handle_event(e, t)
	_tick()


func _hold_to_charge() -> void:
	_touch(AT, true)
	for i in 30:  # 0.5초 정지 → 모으기 (임계 0.3)
		t += DT
		_tick()
	assert_bool(caster.is_gesture_charging()).is_true()


func _old_rule() -> void:
	ctrl.move_data = ctrl.move_data.duplicate()
	ctrl.move_data.charge_flick_dashes = true


func _still_charging(id: String, what: String) -> void:
	assert_bool(caster.is_gesture_charging()).override_failure_message("%s: charge dropped (%s)" % [id, what]).is_true()
	assert_bool(player.is_dashing()).override_failure_message("%s: dashed (%s)" % [id, what]).is_false()


## 멈춰 모으다가 오른쪽으로 휙 100px (0.1초, ~1000px/s): 조준만 바뀌고 모으기는 이어진다, 놓으면 발동.
func test_quick_aim_swipe_keeps_the_charge() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		for i in 6:
			_frame(AT + Vector2(100.0 * (i + 1) / 6.0, 0))
		for i in 3:
			_frame(AT + Vector2(100, 0))
		_still_charging(id, "quick swipe")
		assert_float(caster.aim.aim_dir().angle_to(Vector2.RIGHT)).is_equal_approx(0.0, 0.05)
		_touch(AT + Vector2(100, 0), false)
		assert_array(casts).override_failure_message("%s: no charge cast" % id).contains([SkillCaster.Slot.CHARGE])


## 아래로 조준해 잠깐 멈췄다가 반대쪽(위)으로 휙 넘기기 (180° 넘김, ~1200px/s): 모으기 그대로, 조준은 위.
func test_flip_aim_to_the_other_side_keeps_the_charge() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		for i in 10:
			_frame(AT + Vector2(0, 8.0 * (i + 1)))
		for i in 9:  # 0.15초 멈춤
			_frame(AT + Vector2(0, 80))
		for i in 8:  # 160px을 0.13초에
			_frame(AT + Vector2(-2, 80 - 20.0 * (i + 1)))
		for i in 3:
			_frame(AT + Vector2(-2, -80))
		_still_charging(id, "flip")
		assert_float(caster.aim.aim_dir().y).is_less(-0.9)


## 오른쪽에 조준해 멈췄다가 반지름 100px 둘레로 0.15초 만에 반 바퀴 (빠른 돌리기: 예전 기준이면 1700px/s 튕김).
func test_fast_half_turn_keeps_the_charge() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		for i in 8:
			_frame(AT + Vector2(12.5 * (i + 1), 0))
		for i in 9:
			_frame(AT + Vector2(100, 0))
		for i in 9:
			_frame(AT + Vector2.from_angle(PI * (i + 1) / 9.0) * 100.0)
		_still_charging(id, "fast half turn")
		assert_float(caster.aim.aim_dir().x).is_less(-0.9)


## 앵커 둘레를 반지름 80px로 0.4초에 한 바퀴 (각도가 ±180°를 지난다): 내내 모으는 중, 조준이 손가락을 따라간다.
func test_circling_the_aim_keeps_the_charge() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		for i in 8:
			_frame(AT + Vector2(10.0 * (i + 1), 0))
		var n := 24
		for i in n + 1:
			var a := TAU * i / n
			_frame(AT + Vector2.from_angle(a) * 80.0)
			_still_charging(id, "circle at %d°" % roundi(rad_to_deg(a)))
			assert_float(caster.aim.aim_dir().angle_to(Vector2.from_angle(a))).is_equal_approx(0.0, 0.3)


## 세게 바깥으로 튕겨도 (멈춘 자리에서 200px을 0.08초 = 엄지가 미끄러짐) 기본은 모으기 그대로, 조준만 그쪽 (사용자 2026-11-30, 시험판 5 광개토).
func test_hard_outward_flick_keeps_the_charge_by_default() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		for i in 5:
			_frame(AT + Vector2(40.0 * (i + 1), 0))
		for i in 300:  # 그대로 5초
			_frame(AT + Vector2(200, sin(i * 0.5) * 2.0))
		_still_charging(id, "slip")
		assert_float(caster.aim.aim_dir().x).is_greater(0.9)
		_touch(AT + Vector2(200, 0), false)
		assert_array(casts).override_failure_message("%s: no charge cast" % id).contains([SkillCaster.Slot.CHARGE])


## 사용자 결정 11-30: 터치 취소 = 손 떼기. 기기가 터치를 취소로 보내도 (가장자리로 미끄러짐) 모은 기술은 잠깐 뒤 손 떼기처럼
## 정확히 한 번 나가고, 내닫지 않으며, 같은 취소가 한 번 더 와도 늘지 않는다.
func test_canceled_touch_is_release_by_user_decision_1130() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		_frame(AT + Vector2(60, 0))
		_cancel_touch(AT + Vector2(60, 0))
		assert_array(casts).is_empty()  # 바로는 아님: 앱 전환 취소인지 잠깐 본다
		for i in 4:
			_frame(null)
		_cancel_touch(AT + Vector2(60, 0))  # 기다리는 중 같은 취소가 또 옴: 기다림 그대로 (다시 시작하지 않는다)
		assert_array(casts).is_empty()
		for i in 7:  # 첫 취소 뒤 11프레임 (0.15초 = 9~10프레임에 나감). 다시 시작했다면 4 + 9 = 13프레임 전엔 안 나간다
			_frame(null)
		assert_int(casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s: wait restarted %s" % [id, casts]).is_equal(1)
		for i in 8:
			_frame(null)
		_cancel_touch(AT + Vector2(60, 0))  # 끝난 뒤에 또 와도
		for i in 15:
			_frame(null)
		assert_int(casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s casts %s" % [id, casts]).is_equal(1)
		assert_int(casts.size()).override_failure_message("%s casts %s" % [id, casts]).is_equal(1)
		assert_bool(player.is_dashing()).override_failure_message("%s: dashed" % id).is_false()
		assert_bool(caster.is_gesture_charging()).is_false()


## 앱 전환으로 포커스를 잃을 때 오는 취소는 모은 것을 조용히 버린다 — 취소가 포커스 알림보다 먼저 와도, 나중에 와도.
func test_focus_loss_cancel_drops_the_charge_in_either_order() -> void:
	for first_cancel in [true, false]:
		for id in HEROES:
			_setup(id)
			_hold_to_charge()
			if first_cancel:
				_cancel_touch(AT)
				_frame(null)
				ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			else:
				ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				_cancel_touch(AT)
			for i in 20:
				_frame(null)
			assert_array(casts).override_failure_message("%s cancel_first=%s: cast on focus loss" % [id, first_cancel]).is_empty()
			assert_bool(caster.is_gesture_charging()).is_false()
			ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)  # 돌아오면 다시 평소대로
			_hold_to_charge()
			_cancel_touch(AT)
			for i in 15:
				_frame(null)
			assert_int(casts.count(SkillCaster.Slot.CHARGE)).is_equal(1)


## 기다리는 동안 그 손가락의 진짜 손 뗌은 삼키지 않고 바로 한 번만 낸다 (타이머가 끝나도 더 나가지 않음, Codex 541a9e29).
func test_real_release_during_the_wait_casts_once_now() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		_cancel_touch(AT)
		_frame(null)
		_touch(AT, false)  # 0.15초 안 진짜 손 뗌
		assert_int(casts.count(SkillCaster.Slot.CHARGE)).override_failure_message(id).is_equal(1)
		for i in 20:
			_frame(null)
		assert_int(casts.size()).override_failure_message("%s casts %s" % [id, casts]).is_equal(1)


## 기다리는 동안 새로 누르면 옛 기다림은 버린다: 옛 타이머가 새 누름을 풀지 않는다.
func test_new_press_during_the_wait_drops_the_old_release() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		_cancel_touch(AT)
		_frame(null)
		_touch(AT, true)  # 같은 index로 새 누름
		for i in 30:
			_frame(null)
		assert_array(casts).override_failure_message("%s: old wait fired" % id).is_empty()
		assert_bool(caster.is_gesture_charging()).override_failure_message("%s: new press should charge" % id).is_true()
		_touch(AT, false)
		assert_int(casts.count(SkillCaster.Slot.CHARGE)).is_equal(1)  # 새 모으기만 한 번


class _HopState extends RefCounted:
	func is_playing() -> bool:
		return true


class _HopMain extends Node:  # ZoneHop이 읽는 main 칸만 (Codex 9707a5d5: _hop·노드 찾기·멈춤 순서를 실제로 거치게)
	var player: Player
	var state := _HopState.new()
	var hud: Node = null
	var spawner: EnemySpawner = null
	var run_config: RunConfig = null

	func is_choosing() -> bool:
		return false


## 구역 넘기(ZoneHop._hop)는 main의 TouchController를 찾아 기다리던 발동을 버린 뒤 조작을 멈춘다: 녹은 뒤 새 구역에서 나가지 않는다.
func test_zone_hop_drops_the_pending_release() -> void:
	for id in HEROES:
		_setup(id)
		var m: _HopMain = auto_free(_HopMain.new())
		m.player = player
		add_child(m)
		ctrl.name = "TouchController"
		m.add_child(ctrl)
		var z := ZoneHop.new()
		z.main = m
		m.add_child(z)  # _ready: 안내 그림(view)
		z.set_physics_process(false)
		var zones: Array[ZoneData] = [ZoneData.new(), ZoneData.new()]
		z.plan = ZonePlan.new(zones)
		z.state = ZoneHop.State.AWAIT
		_hold_to_charge()
		_cancel_touch(AT)
		assert_float(ctrl._cancel_wait).is_greater(0.0)  # 기다리는 중
		z._hop()
		assert_int(z.state).is_equal(ZoneHop.State.HOP)
		assert_int(ctrl.process_mode).is_equal(Node.PROCESS_MODE_DISABLED)  # 멈춤까지 갔다
		if z._tween:
			z._tween.kill()  # 뛰기 연출(구역 바꾸기)은 이 시험 밖
		ctrl.process_mode = Node.PROCESS_MODE_INHERIT  # 녹은 뒤처럼
		for i in 20:
			_frame(null)
		assert_array(casts).override_failure_message(id).is_empty()
		assert_bool(caster.is_gesture_charging()).is_false()
		player.set_physics_process(false)
		m.remove_child(ctrl)
		m.remove_child(z)
		z.free()


## 경지 오름 고르기가 열리면 기다리던 발동을 버린다: 고른 뒤 늦게 나가지 않는다.
## SealChoice.open()을 실제로 불러: 장면의 TouchController를 찾아 기다림을 버린 뒤 멈춘다. 닫고 나서도 나가지 않는다.
func test_seal_choice_open_drops_the_pending_release() -> void:
	for id in HEROES:
		_setup(id)
		_hold_to_charge()
		_cancel_touch(AT)
		assert_float(ctrl._cancel_wait).is_greater(0.0)  # 기다리는 중
		add_child(ctrl)  # 장면 안 (TouchController.GROUP)
		var sc: SealChoice = auto_free(SealChoice.new())
		add_child(sc)
		var u := UpgradeDef.new()
		u.id = &"a"
		var ups: Array[UpgradeDef] = [u]
		sc.open(ups, Vector2.ZERO, false, {})
		assert_bool(get_tree().paused).is_true()
		assert_float(ctrl._cancel_wait).is_less(0.0)
		sc.close()
		assert_bool(get_tree().paused).is_false()
		for i in 20:
			_frame(null)
		assert_array(casts).override_failure_message(id).is_empty()
		assert_bool(caster.is_gesture_charging()).is_false()
		remove_child(ctrl)
		remove_child(sc)


func _cancel_touch(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = false
	e.canceled = true
	ctrl.handle_event(e, t)


## 예전 결정(2026-11-24)으로 되돌리는 값 charge_flick_dashes = true: 세게 튕기면 모으기를 버리고 내닫는다.
func test_hard_outward_flick_cancels_into_a_dash_when_switched_on() -> void:
	for id in HEROES:
		_setup(id)
		_old_rule()
		_hold_to_charge()
		for i in 5:
			_frame(AT + Vector2(40.0 * (i + 1), 0))
		assert_bool(caster.is_gesture_charging()).override_failure_message("%s: from hold" % id).is_false()
		assert_bool(player.is_dashing()).override_failure_message("%s: from hold" % id).is_true()
	for id in HEROES:
		_setup(id)
		_old_rule()
		_hold_to_charge()
		for i in 10:
			_frame(AT + Vector2(0, -8.0 * (i + 1)))
		for i in 9:
			_frame(AT + Vector2(0, -80))
		for i in 5:
			_frame(AT + Vector2(0, -80 - 45.0 * (i + 1)))
		assert_bool(player.is_dashing()).override_failure_message("%s: after aiming" % id).is_true()


## 기술 단추로 모으는 중 이동 손가락으로 조준 (독립 검토 ③): 같은 엄한 기준 — 조준 휙은 모으기 유지, 세게 바깥으로 튕기면 취소 + 내닫기.
func test_button_charge_uses_the_same_aim_rule() -> void:
	for id in HEROES:
		_setup(id)
		ctrl.skill_button_enabled = true
		var bc := ctrl.skill_button_center()
		var e := InputEventScreenTouch.new()
		e.index = 1
		e.position = bc
		e.pressed = true
		ctrl.handle_event(e, t)
		_touch(AT, true)
		for i in 30:
			t += DT
			_tick()
		assert_bool(caster.is_charging()).override_failure_message(id + " button charge").is_true()
		for i in 6:
			_frame(AT + Vector2(100.0 * (i + 1) / 6.0, 0))
		assert_bool(caster.is_charging()).override_failure_message(id + ": aim swipe dropped the button charge").is_true()
		assert_bool(player.is_dashing()).is_false()
		for i in 5:
			_frame(AT + Vector2(100.0 + 45.0 * (i + 1), 0))
		assert_bool(player.is_dashing()).override_failure_message(id + ": hard flick").is_true()
		assert_bool(caster.is_charging()).is_false()
