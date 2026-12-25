extends GdUnitTestSuite
## 매화 넓게 = 큰 매화 한 그루가 통째로 더 크게 핀다 (32, PlumTree): 그림은 맞는 반경을 따라 커지고, 꽃잎이 안에서 바깥으로 불며 한 번만 친다.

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


func test_the_tree_grows_with_each_card_and_covers_the_hit() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	assert_object(PlumTree.start(c, s, Vector2.ZERO, 0)).is_null()
	var before := 2.0 * (260.0 + s.ring_edge_px)  # 0장 그림의 지름
	for cards in [1, 2, 3, 4]:
		s.radius = 260.0 + 22.0 * cards
		var n: PlumTree = auto_free(PlumTree.start(c, s, Vector2.ZERO, cards))
		n.set_physics_process(false)
		assert_float(n.reach).is_less_equal(340.0)
		var seen := n.art_side() * PlumTree.ART_FILL
		assert_float(seen / (2.0 * n.reach)).is_between(0.9, 1.0501)
		assert_float(seen).is_greater(before)  # 장마다 눈에 보이게
		before = seen
		assert_float(float((n.art.material as ShaderMaterial).get_shader_parameter("bloom_to"))).is_equal_approx(s.tree_bloom[cards - 1], 0.001)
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
