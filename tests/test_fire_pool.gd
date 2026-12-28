extends GdUnitTestSuite
## 번지는 둥근 불 (35, FirePool): 맞는 틀에 다 번지나, 장판과 함께 살고 끝난 뒤 꺼지나, 다른 장판은 그대로인가.

const FLOOR := "res://data/enemies/patch/myeong_fire_floor.tres"


func _lay(d: GroundPatchData, at: Vector2) -> GroundPatch:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	return GroundPatch.lay(root, d, at, null, self)


## 0.12초 앞에는 없고, 맞는 틀에 판정 원까지.
func test_it_spreads_just_before_the_hit() -> void:
	assert_float(FirePool.reach(0.5)).is_equal(0.0)
	assert_float(FirePool.reach(FirePool.LEAD)).is_equal_approx(0.0, 0.001)
	assert_float(FirePool.reach(0.06)).is_between(0.5, 0.9)
	assert_float(FirePool.reach(0.0)).is_equal(1.0)


## 꺼질 때 바깥 불길이 먼저 잦아든다.
func test_outer_flames_die_first() -> void:
	assert_float(FirePool.burn(0.7, 1.0, 0.35, 0.0)).is_less(FirePool.burn(0.1, 1.0, 0.35, 0.0))
	assert_float(FirePool.burn(0.7, 0.3, 0.0, 0.0)).is_equal(0.0)


func test_pool_lives_with_the_patch() -> void:
	var g := _lay(load(FLOOR), Vector2(40, 60))
	var f := get_tree().get_first_node_in_group(FirePool.GROUP) as FirePool
	assert_object(f).is_not_null()
	assert_object(f.patch).is_same(g)
	assert_float(f.spread).is_equal(1.0)
	assert_vector(f.global_position).is_equal(g.global_position)
	assert_object(g.floor_art).is_null()
	f._process(0.1)
	assert_float(f.dying).is_equal(0.0)
	g.free()
	f._process(0.1)
	assert_float(f.dying).is_greater(0.0)
	f._process(FirePool.OUT_TIME)
	assert_bool(f.is_queued_for_deletion()).is_true()


## 재질 장판(불씨 등)은 예전 그대로.
func test_other_patches_keep_their_look() -> void:
	var g := _lay(load("res://data/enemies/patch/tsushima_fire_jar.tres"), Vector2.ZERO)
	assert_object(g.floor_art).is_not_null()
	var mine := g.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool)
	assert_array(mine).is_empty()
