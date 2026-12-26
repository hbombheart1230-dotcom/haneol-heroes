extends GdUnitTestSuite
## 4번 기 모으기가 안 나가고 사라질 때 (메인 12-13 사용자 결정 M1 + "맞아서 캔슬이면 티가 좀 더 나게"):
## M1(12-26부터 꺼짐, 시험이 90을 넣어 켠다) 첫 마디 전 멀리 끌기 = 모으기 버리고 걷기 (첫 마디 뒤·다 모은 조준은 그대로), 사라지는 모든 길에서 흩어짐(ChargeScatter) 한 번,
## 나가는 길과 화면이 덮는 취소(cancel_all)는 흩어짐 없음, 날며 살아 있는 모으기는 고리 깜빡임. 틀은 charge_cancel_rig.gd.

const Rig := preload("res://tests/charge_cancel_rig.gd")
const HEROES := Rig.HEROES
const AT := Rig.AT

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	if is_instance_valid(r):
		r.free()


func _setup(id: String) -> void:
	r.setup(id)
	r.ctrl.touch_input.apply(r.ctrl.move_data)  # 판에서처럼 손가락 → 이동 값


func _free_hero() -> void:
	r.player.free()
	r.caster.free()


## 누르고 모으기가 막 시작될 때까지 (첫 마디 전).
func _start_charge() -> void:
	r.touch(AT, true)
	for i in 120:
		if r.caster.is_gesture_charging():
			return
		r.frame(null)


func _stage() -> int:
	var sc := r.caster.def_of(SkillCaster.Slot.CHARGE).charge_scaling
	return sc.stage_of(r.caster.input.charge_ratio(r.t))


func _knock() -> void:
	r.player.knock.start(HeroKnockData.Knock.FLY, Vector2.LEFT, HeroKnockData.new())


## M1: 모으기 시작 직후(첫 마디 전) 누른 곳에서 90px 넘게 끌면 모으기를 버리고(흩어짐 한 번) 걷는다. 떼도 안 나감 (네 영웅).
func test_far_drag_before_first_stage_cancels_and_walks() -> void:
	for id in HEROES:
		_setup(id)
		r.m1_on()
		_start_charge()
		assert_bool(r.caster.is_gesture_charging()).override_failure_message(id).is_true()
		var p := AT
		for i in 9:
			p += Vector2(12, 0)  # 0.15초에 108px (걷기 시작하는 손)
			r.frame(p)
		assert_bool(r.caster.is_gesture_charging()).override_failure_message(id + ": 첫 마디 전 멀리 끌기 = 취소").is_false()
		assert_int(r.caster.scatter.count).override_failure_message(id + ": 흩어짐 한 번").is_equal(1)
		r.frame(p + Vector2(4, 0))
		assert_bool(r.player.walk_locked).override_failure_message(id + ": 걷기 잠금 풀림").is_false()
		assert_float(r.player.move_input.x).override_failure_message(id + ": 오른쪽으로 걷는다").is_greater(0.3)
		assert_float(r.ctrl.last_flick_time).override_failure_message(id + ": 내닫기 아님").is_equal(-INF)
		r.touch(p, false)
		assert_array(r.casts).override_failure_message(id).is_empty()
		_free_hero()


## 첫 마디 전이라도 90px 안에서 끌면 (조준 흔들림) 모으기는 이어진다.
func test_short_drag_before_first_stage_keeps_charge() -> void:
	_setup("yi_sun_sin")
	r.m1_on()
	_start_charge()
	var p := AT
	for i in 6:
		p += Vector2(0, 12)  # 72px
		r.frame(p)
	assert_float(r.caster.input.charged_time(r.t)).is_less(SkillGesture.drag_cancel_time(r.caster))
	assert_bool(r.caster.is_gesture_charging()).is_true()
	assert_int(r.caster.scatter.count).is_equal(0)


## 첫 마디가 찬 뒤엔 멀리 끌어도 조준만: 다 모은 조준이 풀리지 않는다 (사용자 '다 모았는데 조준할 때 풀림' 다시 없게, 네 영웅).
func test_far_drag_after_first_stage_only_aims() -> void:
	for id in HEROES:
		for full: bool in [false, true]:
			_setup(id)
			r.m1_on()
			assert_bool(r.hold_to_charge()).is_true()  # 첫 마디까지
			while full and r.caster.input.charge_ratio(r.t) < 1.0:
				r.frame(null)
			var p := AT
			for i in 20:
				p += Vector2(0, 12)  # 240px 아래로
				r.frame(p)
				assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s %s 풀림" % [id, full]).is_true()
			r.touch(p, false)
			assert_array(r.casts).override_failure_message("%s %s" % [id, full]).is_equal([SkillCaster.Slot.CHARGE])
			assert_int(r.caster.scatter.count).is_equal(0)
			_free_hero()


## 기본값 = M1 끔 (12-26 사용자 결정): 모으기 시작 뒤 0.1초에 120px 끌어도 안 풀리고 서서 조준만, 첫 칸이 찬 뒤 떼면 한 번 나간다 (네 영웅).
func test_default_fast_drag_keeps_charge_and_fires_once() -> void:
	for id in HEROES:
		_setup(id)
		_start_charge()
		var p := AT
		for i in 6:
			p += Vector2(0, 20)
			r.frame(p)
			assert_bool(r.caster.is_gesture_charging()).override_failure_message(id + ": 끄는 중 풀림").is_true()
		assert_float(r.caster.input.charged_time(r.t)).override_failure_message(id + ": M1이 보던 시간 안").is_less(SkillGesture.drag_cancel_time(r.caster))
		assert_bool(r.player.walk_locked).override_failure_message(id + ": 서서 조준만").is_true()
		assert_int(r.caster.scatter.count).override_failure_message(id).is_equal(0)
		while _stage() < 1:
			r.frame(null)
		r.touch(p, false)
		r.tick()
		assert_array(r.casts).override_failure_message(id).is_equal([SkillCaster.Slot.CHARGE])
		assert_bool(r.player.is_dashing()).override_failure_message(id + ": 내닫기 아님").is_false()
		_free_hero()


## 기본값: 120px 끌고 첫 칸 전에 떼면 지금처럼 안 나가고 흩어짐 한 번, 내닫지도 않는다 (네 영웅).
func test_default_fast_drag_released_before_first_stage_does_not_fire() -> void:
	for id in HEROES:
		_setup(id)
		_start_charge()
		var p := AT
		for i in 3:
			p += Vector2(0, 40)
			r.frame(p)
		assert_bool(r.caster.is_gesture_charging()).override_failure_message(id + ": 떼기 전엔 안 풀림").is_true()
		assert_int(_stage()).override_failure_message(id + ": 첫 칸 전").is_equal(0)
		r.touch(p, false)
		r.tick()
		assert_array(r.casts).override_failure_message(id).is_empty()
		assert_int(r.caster.scatter.count).override_failure_message(id).is_equal(1)
		assert_bool(r.player.is_dashing()).override_failure_message(id + ": 내닫기 아님").is_false()
		_free_hero()


## 기본값: 누르고 바로 끄는 손은 지금처럼 걷는다 (모으기 시작 전 판정은 그대로, 네 영웅).
func test_default_drag_right_after_press_still_walks() -> void:
	for id in HEROES:
		_setup(id)
		r.touch(AT, true)
		var p := AT
		for i in 45:  # 0.75초: 모으기 시작 시간을 넘겨도 걷기
			p += Vector2(5, 0)
			r.frame(p)
		assert_bool(r.caster.is_gesture_charging()).override_failure_message(id).is_false()
		assert_bool(r.player.walk_locked).override_failure_message(id).is_false()
		assert_float(r.player.move_input.x).override_failure_message(id + ": 오른쪽으로 걷는다").is_greater(0.3)
		r.touch(p, false)
		assert_array(r.casts).override_failure_message(id).not_contains([SkillCaster.Slot.CHARGE])
		_free_hero()


## 보통으로 나가면 흩어짐 없음.
func test_no_scatter_when_charge_fires() -> void:
	_setup("gwanggaeto")
	assert_bool(r.hold_to_charge()).is_true()
	r.touch(AT, false)
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])
	assert_int(r.caster.scatter.count).is_equal(0)
	assert_bool(r.caster.scatter.active()).is_false()


## 첫 마디 전에 뗌 (규칙 C2 그대로 안 나감): 흩어짐이 보인다.
func test_scatter_on_release_before_first_stage() -> void:
	_setup("shin_saimdang")
	_start_charge()
	assert_int(_stage()).is_equal(0)
	r.touch(AT, false)
	assert_array(r.casts).is_empty()
	assert_int(r.caster.scatter.count).is_equal(1)
	assert_bool(r.caster.scatter.active()).is_true()
	for i in 30:
		r.frame(null)  # 0.3초 안팎으로 사라진다
	assert_bool(r.caster.scatter.active()).is_false()


## 쿨타임 중 모아 뗌 (규칙 C1 그대로 안 나감): 흩어짐.
func test_scatter_on_cooldown_release() -> void:
	_setup("yi_sun_sin")
	assert_bool(r.hold_to_charge()).is_true()
	r.caster._cd[SkillCaster.Slot.CHARGE] = 5.0
	r.touch(AT, false)
	assert_array(r.casts).is_empty()
	assert_int(r.caster.scatter.count).is_equal(1)


## 날며 뗀 모으기: 들고 있는 동안 고리가 깜빡이며 남고, 일어나 나가면 흩어짐 없음.
func test_knocked_release_blinks_then_fires() -> void:
	_setup("gwanggaeto")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	assert_float(ChargeView.ring_blink(r.caster, 0.1)).override_failure_message("쥔 채 날아감도 깜빡").is_less(1.0)
	r.touch(AT, false)
	assert_bool(ChargeView.held_ring(r.caster)).is_true()
	var lo := 1.0
	var hi := 0.0
	for i in 20:
		var b := ChargeView.ring_blink(r.caster, i * 0.02)
		lo = minf(lo, b)
		hi = maxf(hi, b)
	assert_float(lo).is_less(0.5)
	assert_float(hi).is_greater(0.9)
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_equal([SkillCaster.Slot.CHARGE])
	assert_bool(ChargeView.held_ring(r.caster)).is_false()
	assert_float(ChargeView.ring_blink(r.caster, 0.1)).is_equal(1.0)
	assert_int(r.caster.scatter.count).is_equal(0)


## 날며 뗀 모으기를 같은 손가락(0번) 새 누름이 버림: 흩어짐 한 번 (뗀 뒤라 input은 비어 TouchController의 재누름 cancel_input은
## 안 불리고, cancel_input이 불리는 길도 흩어짐 뒤 knock_release를 지워 drop과 겹치지 않는다).
func test_scatter_when_new_press_drops_knocked_release() -> void:
	_setup("sejong")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, false)
	r.t += 0.1
	assert_bool(r.caster.knock_release.pending()).is_true()
	r.touch(AT, true)
	assert_int(r.caster.scatter.count).is_equal(1)
	r.caster.cancel_input()  # 그 뒤 다른 길로 또 지워져도 더 흩어지지 않는다 (새 누름은 아직 판정 전)
	assert_int(r.caster.scatter.count).is_equal(1)
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()


## 날며 뗀 뒤 죽음: 흩어짐 한 번.
func test_scatter_when_knocked_release_dies() -> void:
	_setup("yi_sun_sin")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, false)
	r.player.health.kill()
	r.player.knock.stop()
	r.tick()
	assert_int(r.caster.scatter.count).is_equal(1)
	assert_bool(ChargeView.held_ring(r.caster)).is_false()


## 쿨타임 중 모아 날며 뗌: 그때 안 나감이 정해지니 흩어짐도 그때.
func test_scatter_on_knocked_cooldown_release() -> void:
	_setup("shin_saimdang")
	assert_bool(r.hold_to_charge()).is_true()
	r.caster._cd[SkillCaster.Slot.CHARGE] = 5.0
	_knock()
	r.touch(AT, false)
	assert_int(r.caster.scatter.count).is_equal(1)
	assert_bool(ChargeView.held_ring(r.caster)).is_false()


## 화면이 덮는 취소(cancel_all: 앱 전환·패·설정)는 조용히, 그 밖의 입력 취소(cancel_input)는 흩어짐.
func test_cancel_all_quiet_cancel_input_loud() -> void:
	_setup("gwanggaeto")
	assert_bool(r.hold_to_charge()).is_true()
	r.ctrl.cancel_all()
	assert_int(r.caster.scatter.count).is_equal(0)
	assert_bool(r.hold_to_charge()).is_true()
	r.caster.cancel_input()
	assert_int(r.caster.scatter.count).is_equal(1)
	r.caster.cancel_input()  # 모으는 게 없으면 흩어짐 없음
	assert_int(r.caster.scatter.count).is_equal(1)


## 흩어짐 모습 값: 붉은·금빛 없음 (발동·적 위험과 다르게), 0.3초 안팎, 글씨 '흩어짐'.
func test_scatter_look_is_not_red_or_gold() -> void:
	var d := ChargeScatter.data()
	assert_str(d.label).is_equal("흩어짐")
	assert_float(d.time).is_between(0.2, 0.45)
	for col: Color in [d.ink, d.label_color]:
		assert_float(col.s).override_failure_message(str(col)).is_less(0.25)  # 먹·흰색 (채도 낮음: 붉은·금빛은 0.6 넘음)
		if col.s >= 0.05:  # 빛깔이 조금이라도 있으면 붉은(0.95~0.05)·금빛(0.08~0.17) 쪽이 아님
			assert_bool(col.h > 0.05 and col.h < 0.95 and not (col.h > 0.08 and col.h < 0.17)).override_failure_message(str(col)).is_true()


## 날거나 쓰러진 동안엔 첫 마디 전 멀리 끌어도 M1 없음 (걸을 수 없고, 쥔 모으기는 깜빡이며 살아 있음).
func test_no_m1_while_knocked() -> void:
	_setup("gwanggaeto")
	r.m1_on()
	_start_charge()
	_knock()
	var p := AT
	for i in 9:
		p += Vector2(12, 0)
		r.frame(p)
	assert_bool(r.caster.is_gesture_charging()).is_true()
	assert_int(r.caster.scatter.count).is_equal(0)


## 한 입력에 흩어짐은 한 번: 모으는 중 같은 손가락이 또 눌림(뗌을 놓침) → cancel_input 한 번, 새 누름의 drop은 겹치지 않는다.
func test_one_scatter_per_lost_charge() -> void:
	_setup("yi_sun_sin")
	assert_bool(r.hold_to_charge()).is_true()
	r.touch(AT, true)  # 같은 손가락 0번이 또 눌림
	assert_int(r.caster.scatter.count).is_equal(1)  # 날며 뗀 뒤 새 누름(drop)은 test_scatter_when_new_press_drops_knocked_release


## 예전 규칙(세게 튕기면 모으기 버리고 내닫기, charge_flick_dashes)으로 버린 모으기도 흩어짐 한 번 (모으기가 사라지는 모든 길, 메인 12-13).
func test_scatter_when_flick_drops_charge_old_rule() -> void:
	_setup("yi_sun_sin")
	r.old_rule()
	r.ctrl.touch_input.apply(r.ctrl.move_data)
	assert_bool(r.hold_to_charge()).is_true()
	var p := AT
	for i in 4:
		p += Vector2(90, 0)  # 세게 튕김
		r.frame(p)
	assert_bool(r.caster.is_gesture_charging()).is_false()
	assert_int(r.caster.scatter.count).is_equal(1)


## 쥔 채(모으는 중) 날아가는 동안 같은 손가락이 또 눌림 (뗌을 놓침): 흩어짐 한 번, 일어나도 안 나감.
func test_knocked_holding_same_finger_repress_scatters_once() -> void:
	_setup("sejong")
	assert_bool(r.hold_to_charge()).is_true()
	_knock()
	r.touch(AT, true)  # 0번이 또 눌림 → cancel_input
	assert_int(r.caster.scatter.count).is_equal(1)
	r.player.knock.stop()
	r.tick()
	assert_array(r.casts).is_empty()
	assert_int(r.caster.scatter.count).is_equal(1)


## 흩어지는 중에 또 흩어짐: 겹치지 않는다 (소리·글씨 한 번, 조각 자리 그대로). 끝난 뒤엔 다시 보인다.
func test_burst_while_scattering_does_not_stack() -> void:
	_setup("yi_sun_sin")
	r.caster.scatter.burst(r.caster)
	r.caster.scatter.burst(r.caster)
	assert_int(r.caster.scatter.count).is_equal(1)
	for i in 30:
		r.frame(null)
	r.caster.scatter.burst(r.caster)
	assert_int(r.caster.scatter.count).is_equal(2)


## 쥔 채 그냥 죽음(날지 않음): 흩어짐 없음 — 죽음 화면이 그 신호 (메인 12-13 목록은 '맞아서 날아가다 죽음'만).
func test_death_while_holding_is_not_a_scatter() -> void:
	_setup("gwanggaeto")
	assert_bool(r.hold_to_charge()).is_true()
	r.player.health.kill()
	r.tick()
	r.touch(AT, false)
	assert_int(r.caster.scatter.count).is_equal(0)
	assert_array(r.casts).is_empty()
