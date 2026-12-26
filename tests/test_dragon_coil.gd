extends GdUnitTestSuite
## 짝패 울돌목의 용 (32, 메인 12-26): 해룡참을 다시 부르지 않는 전용 효과, 반지름 300·나선 330도·0.2초 모임.

func test_pair_uses_coil_effect() -> void:
	var def := load("res://data/upgrades/synergies/yi_pair_dragon.tres") as SynergyDef
	assert_object(def).is_not_null()
	var eff := def.effect as SynergyDragonCoil
	assert_object(eff).is_not_null()
	assert_float(eff.reach).is_equal(300.0)
	assert_float(eff.gather).is_equal(0.2)
	assert_float(eff.arc_deg).is_less(360.0)  # 완전한 동그라미가 아니라 나선


func test_damage_is_positive_ratio_of_tap() -> void:
	var tap := HaeryongSkill.new()
	tap.damage = 40
	var eff := SynergyDragonCoil.new()
	eff.ratio = 0.5
	assert_int(eff._damage(tap)).is_equal(20)
