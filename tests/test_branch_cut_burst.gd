extends GdUnitTestSuite
## 순신 칼자국 터짐 (사용자 12-20·12-22 '때릴 때 적 몸에 칼날이 크게'): 몸 위 칼획을 안 그리고, 먹 튐은 거인도 작고 짧게.

const RULE_PATH := "res://data/upgrades/branch_rules/yi_sun_sin_cut.tres"


func _look() -> BranchCutLook:
	var def := load(RULE_PATH) as SynergyDef
	var rule := def.effect as BranchRuleCut
	return rule.look if rule else null


func test_no_stroke_over_the_body() -> void:
	var lk := _look()
	assert_object(lk).is_not_null()
	assert_object(lk.burst_tex).is_null()
	assert_object(lk.splat_tex).is_not_null()
	assert_object(lk.stroke_tex).is_not_null()  # 머리 위 작은 줄은 그대로


func test_splat_stays_small_and_short_even_on_giants() -> void:
	var lk := _look()
	for radius: float in [20.0, 111.0, 400.0]:
		assert_float(BranchCutLayer.splat_px(radius * lk.burst_scale, 1.0, lk)).is_less_equal(90.0)
	assert_float(lk.splat_time).is_less_equal(0.25)
