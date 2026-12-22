extends GdUnitTestSuite
## 무대 원소 (12-21): 원소 없는 정예·중장 벌(stage_element 켬)은 이 판 StageTheme.element를 빌린다. 스위치 '지금'이면 예전 그대로.

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)
	EnemyFxSet.stage_now = null


func _el(name: StringName) -> BossElementSet:
	var el := BossElementSet.new()
	el.element = name
	return el


func test_borrow_only_when_flagged() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var plain := EnemyFxSet.new()
	assert_object(plain.element_set()).is_null()
	var elite := EnemyFxSet.new()
	elite.stage_element = true
	assert_object(elite.element_set()).is_same(EnemyFxSet.stage_now)


func test_own_element_wins() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	fx.element = _el(&"wind")
	assert_object(fx.element_set()).is_same(fx.element)


func test_no_stage_element_is_none() -> void:
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	assert_object(fx.element_set()).is_null()
	BossElementSwitch.set_on(true)
	assert_bool(BossElementFx.on(fx)).is_false()
	assert_bool(BossBrush.on(fx)).is_false()


func test_switch_now_unchanged() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	BossElementSwitch.set_on(false)
	assert_bool(BossElementFx.on(fx)).is_false()
	assert_bool(BossBrush.on(fx)).is_false()
	var v := SkillVfxData.new()
	assert_object(BossElementFx.swap_any(fx, v)).is_same(v)
	BossElementSwitch.set_on(true)
	assert_bool(BossElementFx.on(fx)).is_true()
	assert_bool(BossBrush.on(fx)).is_true()


func test_stage_apply_sets_and_clears() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	StageApply.stage(null, null)  # 무대 없음 → 되돌림
	assert_object(EnemyFxSet.stage_now).is_null()


func test_stage_field_exists_and_empty_by_default() -> void:
	var st := StageTheme.new()
	assert_object(st.element).is_null()
	for p in ["res://data/stages/chochungdo.tres", "res://data/stages/chochungdo2_garden.tres", "res://data/stages/mukpodo_garden.tres"]:
		if ResourceLoader.exists(p):
			assert_bool(load(p) is StageTheme).is_true()


## 공용 기술 그림 원소 색 (12-22, BossElementSet.move_ramp·move_time): 비운 값 = 지금 동작 (군대 색·시간 그대로),
## 넣으면 빌리는 정예·중장만 원소 띠·시간 배율, 제 원소가 있는 대장 벌·스위치 지금은 그대로.
func test_move_ramp_default_is_now() -> void:
	var was := BossElementSwitch.is_on()
	var mid := load("res://data/vfx/enemy/garden_mid_fx.tres") as EnemyFxSet
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.move_tag = &"칼2"
	var base := MoveVfxTable.data().vfx(d.move_tag)
	var el := BossElementSet.new()
	EnemyFxSet.stage_now = el
	BossElementSwitch.set_on(true)
	EnemyAttackFx._tinted.clear()
	var v := EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE)
	assert_object(v.ramp).is_same(mid.move_ramp)  # 비운 값: 군대 색 그대로
	assert_float(v.decal_time).is_equal(base.decal_time)
	el.move_ramp = load("res://data/vfx/ramp/element_moss.tres") as VfxRamp
	el.move_time = {&"칼2": 0.5}
	EnemyAttackFx._tinted.clear()
	v = EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE)
	assert_object(v.ramp).is_same(el.move_ramp)
	var fr := BossFxFrame.tier_frame(2)
	var st := EnemyAttackFx.framed(v, mid, 2, fr)
	var tm := BossElementFx.timed(mid, d, st)
	assert_float(tm.decal_time).is_equal_approx(st.decal_time * 0.5, 0.0001)  # 틀이 세운 시간에 배율
	if st.stack:
		assert_float(tm.stack.delays[0]).is_equal_approx(st.stack.delays[0] * 0.5, 0.0001)
	var other := EnemyAttackData.new()
	other.move_tag = &"칼1"
	assert_object(BossElementFx.timed(mid, other, st)).is_same(st)  # 없는 번호 = 그대로
	var own := mid.duplicate() as EnemyFxSet  # 제 원소가 있는 벌(대장)은 빌리기 아님
	own.element = el
	assert_object(BossElementFx.move_ramp(own)).is_same(mid.move_ramp)
	BossElementSwitch.set_on(false)
	EnemyAttackFx._tinted.clear()
	assert_object(EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE).ramp).is_same(mid.move_ramp)
	BossElementSwitch.set_on(was)
	EnemyFxSet.stage_now = null
	EnemyAttackFx._tinted.clear()
