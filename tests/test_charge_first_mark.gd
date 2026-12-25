extends GdUnitTestSuite
## 첫 마디는 모으기 시작 뒤 0.08초 (ChargeScaling.first_stage_time, 사용자 12-25 "시작하자마자 놔도 나가게"). 네 영웅.
## 둘째 마디·다 모으는 때는 그대로, 0.08초 전에 떼면 예전처럼 안 나감. 틀은 charge_cancel_rig.gd (진짜 터치).

const Rig := preload("res://tests/charge_cancel_rig.gd")

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	if is_instance_valid(r):
		r.free()


## 모으기 시작 뒤 after초에 뗀다. 반환: 떼기 직전의 [칸, 충전량].
func _release_after(id: String, after: float) -> Array:
	r.setup(id)
	r.ctrl.touch_input.apply(r.ctrl.move_data)
	r.touch(Rig.AT, true)
	var at := r.caster.input.threshold() + after  # 누른 시각 0
	r.t = at
	r.caster.tick(Rig.DT, at)
	assert_bool(r.caster.is_gesture_charging()).override_failure_message(id).is_true()
	var k := r.caster.input.charge_ratio(at)
	var stage := r.caster.def_of(SkillCaster.Slot.CHARGE).charge_scaling.stage_of(k)
	r.touch(Rig.AT, false)
	return [stage, k]


func _free_hero() -> void:
	r.player.free()
	r.caster.free()


func test_first_mark_fills_at_008_for_every_hero() -> void:
	for id: String in Rig.HEROES:
		var got := _release_after(id, 0.085)
		assert_int(got[0]).override_failure_message(id).is_equal(1)
		assert_float(got[1]).override_failure_message(id + ": 첫 마디 세기 그대로").is_equal_approx(1.0 / 3.0, 0.001)
		assert_array(r.casts).override_failure_message(id).is_equal([SkillCaster.Slot.CHARGE])
		assert_float(SkillGesture.min_charge_time(r.caster)).override_failure_message(id).is_equal_approx(0.08, 0.001)
		_free_hero()


func test_release_before_008_casts_nothing() -> void:
	for id: String in Rig.HEROES:
		var got := _release_after(id, 0.07)
		assert_int(got[0]).override_failure_message(id).is_equal(0)
		assert_array(r.casts).override_failure_message(id).is_empty()
		assert_bool(r.caster.is_ready(SkillCaster.Slot.CHARGE)).override_failure_message(id).is_true()
		_free_hero()


## 둘째 마디(2/3)·다 모음(1.0)은 예전 때 그대로, 그 사이 충전량도 시간에 비례.
func test_later_marks_keep_their_time() -> void:
	for id: String in Rig.HEROES:
		r.setup(id)
		var full := r.caster.input.full_charge_time
		var sc := r.caster.def_of(SkillCaster.Slot.CHARGE).charge_scaling
		r.caster.input.press(0, 0.0, SkillInput.Source.GESTURE, 0.35)
		r.caster.input.update(0.35)
		for row: Array in [[0.5, 0.5, 1], [0.65, 0.65, 1], [0.68, 0.68, 2], [0.99, 0.99, 2], [1.0, 1.0, 3]]:
			var k := r.caster.input.charge_ratio(0.35 + full * float(row[0]) + 0.000001)
			assert_float(k).override_failure_message("%s %s" % [id, row]).is_equal_approx(row[1], 0.001)
			assert_int(sc.stage_of(k)).override_failure_message("%s %s" % [id, row]).is_equal(row[2])
		r.caster.input.reset()
		_free_hero()


## 내닫기 연계(반격) 안에서 첫 칸이 찬 뒤 뗐어도, 첫 1/3 안이면 예전처럼 반격이 나간다 (첫 칸이 빼앗지 않게).
func test_early_release_in_counter_window_still_counters() -> void:
	for id: String in Rig.HEROES:
		r.setup(id)
		r.ctrl.touch_input.apply(r.ctrl.move_data)
		r.touch(Rig.AT, true)
		var at := r.caster.input.threshold() + 0.15
		r.t = at
		r.caster.tick(Rig.DT, at)
		r.caster.open_counter(1.0)
		r.player._since_dash_end = 0.0  # 내닫기가 막 끝남 (연계 안)
		r.touch(Rig.AT, false)
		assert_array(r.casts).override_failure_message(id).is_equal([SkillCaster.Slot.COUNTER])
		_free_hero()
