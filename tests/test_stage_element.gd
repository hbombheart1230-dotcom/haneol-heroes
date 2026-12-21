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
