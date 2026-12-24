extends GdUnitTestSuite
## 와키 사슬 끝 베기의 스치는 사슬 (ChainLashFx, 29): 뻗었다 거두고 스스로 치운다. 쇠사슬 끌기(디버프)에는 안 붙는다.


func test_reach_goes_out_and_back() -> void:
	assert_float(ChainLashFx.reach(0.0)).is_equal(0.0)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT)).is_equal_approx(1.0, 0.001)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT + ChainLashFx.STAY)).is_equal_approx(1.0, 0.001)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT + ChainLashFx.STAY + ChainLashFx.BACK)).is_equal_approx(0.0, 0.001)
	assert_float(ChainLashFx.OUT + ChainLashFx.STAY + ChainLashFx.BACK).is_equal_approx(0.2, 0.001)


func test_only_the_chain_cut_lashes_and_it_cleans_up() -> void:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var hero := Node2D.new()
	world.add_child(hero)
	hero.position = Vector2(0, 200)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/waegun_commander.tres")
	e.target = hero
	world.add_child(e)
	e.set_physics_process(false)
	var hook: EnemyAttackData = null
	for p: EnemyAttackData in e.data.patterns:
		if p.move_name == "쇠사슬 끌기":
			hook = p
	assert_object(hook).is_not_null()
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = hero.position
	assert_object(ChainLashFx.strike(e, hook)).is_null()
	var v := ChainLashFx.strike(e, hook.follow_up)
	assert_object(v).is_not_null()
	v.set_process(false)
	v._process(ChainLashFx.OUT)
	assert_int(v._links.centres().size()).is_greater(2)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v._process(0.2)
	assert_bool(v.is_queued_for_deletion()).is_true()
