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


## 12-29: 끝을 지나 더 나가지 않는 용도 머리는 끝에서 보던 쪽 그대로다 (나아감이 0이라 화면 오른쪽으로 홱 돌던 것).
func test_head_keeps_its_way_after_the_sweep() -> void:
	var fx: InkDragonFx = auto_free(InkDragonFx.new())
	fx.data = SynergyDragonCoil.new()._data()
	fx.reach = 300.0 / fx.data.radius_k
	fx.half = deg_to_rad(165.0)
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		fx.dir = dir
		var last := fx.path_way(0.99).angle()
		for p in [1.02, 1.5, 2.0]:
			assert_float(absf(angle_difference(last, fx.path_way(p).angle()))).is_less(0.15)


## 울돌목의 용도 머리부터 꼬리로 마르고, 머리는 휘감은 뒤 0.17초 또렷하다.
func test_coil_dries_from_the_head() -> void:
	var fx: InkDragonFx = auto_free(InkDragonFx.new())
	fx.data = SynergyDragonCoil.new()._data()
	assert_float(fx.dry_from() - fx.data.sweep_time).is_equal_approx(0.17, 0.001)
	fx._t = lerpf(fx.dry_from(), fx.life(), 0.5)
	assert_float(fx.ink_left(1.0)).is_equal(0.0)
	assert_float(fx.ink_left(0.0)).is_equal(1.0)
