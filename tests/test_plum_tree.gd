extends GdUnitTestSuite
## 매화 넓게 (32, PlumTree): 고리 둘레의 가지와 꽃이 맞는 반경을 따라 커지고 장마다 늘며, 꽃잎이 안에서 바깥으로 불며 한 번만 친다.

const SA := preload("res://data/heroes/shin_saimdang.tres")

var _p: Player
var _all: Array = []


func _ctx() -> SkillContext:
	_p = Player.new()
	_p.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	_p.add_child(h)
	add_child(auto_free(_p))
	var c := SkillContext.new()
	c.player = _p
	c.world = self
	c.hit_stop_enabled = false
	_all = []
	c.enemy_source = func() -> Array: return _all
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	c.fx = fx
	return c


func _soldier(at: Vector2) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 99999
	e.health.current = 99999
	_all.append(e)
	return e


func test_the_blossoms_grow_with_each_card_along_the_ring() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	assert_object(PlumTree.start(c, s, Vector2.ZERO, 0)).is_null()
	var before := 0.0
	for cards in [1, 2, 3, 4]:
		s.radius = 260.0 + 22.0 * cards
		var n: PlumTree = auto_free(PlumTree.start(c, s, Vector2.ZERO, cards))
		n.set_physics_process(false)
		assert_float(n.reach).is_less_equal(340.0)
		assert_int(n._clumps.size()).is_equal(3)
		var long := 0.0
		var far := 0.0
		for clump in n._clumps:
			var knots: PackedVector2Array = clump["knots"]
			for i in range(1, knots.size()):
				long += knots[i].distance_to(knots[i - 1])
			var kinds := [0, 0, 0, 0]
			for f: Array in clump["flowers"]:
				kinds[f[1]] += 1
				far = maxf(far, (f[0] as Vector2).length())
			assert_int(kinds[PlumTree.BIG]).is_equal(1)  # 묶음마다 큰 꽃 하나 (같은 꽃을 늘어놓지 않는다)
			assert_int(kinds[PlumTree.SIDE]).is_equal(1)
			assert_int(kinds[PlumTree.BUD]).is_between(1, 2)
		assert_float(long).is_greater(before * 1.1)  # 장마다 꽃이 아니라 가지가 길어진다
		before = long
		assert_float(far / n.reach).is_between(0.85, 1.1)  # 꽃이 맞는 끝에
		assert_bool(SkillArtLayer.lowers(n)).is_true()


func test_petals_blow_outward_hit_once_and_throw_the_soldier_out() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	var near := _soldier(Vector2(0, 60))
	var far := _soldier(Vector2(0, s.radius - 10.0))
	var away := _soldier(Vector2(0, -s.radius - 150.0))
	var at := {}
	for e: Enemy in _all:
		at[e] = []
	var tick := [0]
	for e: Enemy in _all:
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: at[e].append(tick[0]))
	var n: PlumTree = auto_free(PlumTree.start(c, s, Vector2.ZERO, 1))
	n.set_physics_process(false)
	for i in 60:
		tick[0] = i
		n._physics_process(1.0 / 60.0)
	assert_array([at[near].size(), at[far].size(), at[away].size()]).is_equal([1, 1, 0])
	assert_int(at[near][0]).is_less(at[far][0])
	assert_bool(far.launch.active()).is_true()


## 화폭·발묵으로 모아 둔 떼 (누를 때 묶였거나 느려진 적)는 꽃잎에 맞되 날아가지 않는다.
func test_petals_do_not_scatter_a_held_crowd() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	var slowed := _soldier(Vector2(0, 80))
	var free := _soldier(Vector2(80, 0))
	slowed.slow(0.5, 5.0)
	var n: PlumTree = auto_free(PlumTree.start(c, s, Vector2.ZERO, 1))
	n.set_physics_process(false)
	for i in 60:
		n._physics_process(1.0 / 60.0)
	assert_int(slowed.health.current).is_less(99999)
	assert_bool(slowed.launch.active()).is_false()
	assert_bool(free.launch.active()).is_true()
