extends GdUnitTestSuite
## 기 모으기 칸·단계 피해 (사용자 12-08 '응 추천대로'): 배율은 한 번만, 뒤 물결 비율은 다시 키우지 않는다, 먹 독은 끝 멈춤 없이.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")


func test_back_ratio_not_rescaled() -> void:
	var d := YI.kit.charge as HaeilSkill
	var s := TapCombo.scaled_def(d, 2.0) as HaeilSkill
	assert_float(s.back_hit_ratio).is_equal_approx(d.back_hit_ratio, 0.0001)  # 앞 물결만 커지고 뒤 비율은 그대로
	assert_int(s.max_damage).is_equal(roundi(d.max_damage * 2.0))


func test_fill_and_growth_multiply_once() -> void:
	var cs := (YI.kit.charge as HaeilSkill).charge_scaling
	assert_float(cs.damage_mult(0.0, 0)).is_equal_approx(cs.fill_damage[0] * cs.growth_damage[0], 0.0001)
	assert_float(cs.damage_mult(1.0, 0)).is_equal_approx(cs.fill_damage[3] * cs.growth_damage[0], 0.0001)


func test_empty_tables_keep_old() -> void:
	var cs := ChargeScaling.new()
	assert_float(cs.damage_mult(1.0, 9)).is_equal(1.0)


func test_ink_mark_ends_quiet() -> void:
	var z := DamageZone.new()
	assert_bool(z.quiet_end).is_false()  # 다른 영역은 예전처럼 마지막 큰 한 번
	assert_int((SA.kit.charge as CanvasSkill).mark_damage).is_greater(0)
	z.free()
