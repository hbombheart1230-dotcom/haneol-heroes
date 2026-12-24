extends GdUnitTestSuite
## 죽림공 낫 2연의 벤 자국 (BladeCutFx, 29): 한쪽 끝 → 다른 끝으로 0.08초 안에, 꼬리부터 마름, 띠 밖으로 안 나감, 두 타 다 날이 겨눈 쪽.

const CUT := "res://data/vfx/flow/jungnim_scythe.tres"


func test_draws_fast_then_dries() -> void:
	var d: BladeCutData = load(CUT)
	assert_float(d.draw).is_less_equal(0.08)
	assert_float(BladeCutFx.at_time(d, 0.0).x).is_equal_approx(d.start_k, 0.001)
	assert_float(BladeCutFx.at_time(d, d.draw).x).is_equal_approx(1.0, 0.001)
	assert_float(BladeCutFx.at_time(d, d.draw).y).is_equal(0.0)
	assert_float(BladeCutFx.at_time(d, d.draw + d.hold + d.dry).y).is_equal_approx(1.0, 0.001)


func test_stays_inside_the_band() -> void:
	var d: BladeCutData = load(CUT)
	for i in 21:
		var s := i / 20.0
		var y := BladeCutFx.edge(d, s, 150.0)
		assert_float(y).is_less_equal(75.0)
		assert_float(y - BladeCutFx.thickness(d, s, 150.0)).is_greater_equal(-75.0)
	assert_float(BladeCutFx.edge(d, 0.5, 150.0)).is_equal_approx(75.0, 0.01)  # 가운데 = 판정 끝


func test_both_hits_put_the_edge_on_the_far_side() -> void:
	var el: BossElementSet = load("res://data/vfx/element/jungnim_leaves.tres")
	assert_object(el.own_cut).is_not_null()
	assert_object(FxWarmup.flow_shader(el.own_cut)).is_same(BladeCutFx.SHADER)
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	for way: Vector2 in [Vector2(260, 180), Vector2(-260, 180)]:
		var from := Vector2(0, 100) - way * 0.5
		var fx := BladeCutFx.play(world, el.own_cut, from, from + way, 150.0, Vector2.DOWN)
		fx.set_process(false)
		var mid := fx.to_global(Vector2(fx._len * 0.5, BladeCutFx.edge(el.own_cut, 0.5, 150.0)))
		assert_float(mid.y).is_greater(100.0)


## 부채꼴 (공용 부품): 날이 판정 끝을 따라 돌고 밖으로 안 나간다.
func test_cone_edge_follows_the_hit_rim() -> void:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var fx := BladeCutFx.cone(world, load(CUT), Vector2.ZERO, Vector2.DOWN, 200.0, 100.0, 1.0)
	fx.set_process(false)
	for i in 11:
		var p := fx.to_global(fx.at(i / 10.0, 0.0))
		assert_float(p.length()).is_equal_approx(200.0, 0.1)
		assert_float(absf(p.angle_to(Vector2.DOWN))).is_less_equal(deg_to_rad(50.1))


## 이름으로 고르기: cuts가 먼저, null이면 그 기술만 뺀다. 띠가 아닌 기술은 이름이 있어야만.
func test_cuts_are_picked_by_name() -> void:
	var c: BladeCutData = load(CUT)
	var s := BossElementSet.new()
	s.own_cut = c
	s.cuts = {"뺄 것": null, "부채 베기": c}
	var band := EnemyAttackData.new()
	band.kind = EnemyAttackData.Kind.THRUST
	band.length = 100.0
	band.width = 300.0
	var fan := EnemyAttackData.new()
	fan.kind = EnemyAttackData.Kind.CONE
	assert_object(s.cut_for("아무 띠", band)).is_same(c)
	assert_object(s.cut_for("뺄 것", band)).is_null()
	assert_object(s.cut_for("부채 베기", fan)).is_same(c)
	assert_object(s.cut_for("다른 부채", fan)).is_null()
