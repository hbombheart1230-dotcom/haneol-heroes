extends GdUnitTestSuite
## 매화 넓게 = 큰 매화 밖에 작은 매화가 장 수만큼 핀다 (32, PlumBuds): 적이 많은 곳부터, 서로와 큰 꽃에 겹치지 않고, 한 번만 친다.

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


func test_one_bud_per_card_apart_and_outside_the_big_blossom() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	assert_object(PlumBuds.start(c, s, Vector2.ZERO, 0)).is_null()
	for cards in [1, 2, 3, 4]:
		var spots := PlumBuds.pick(c, s, Vector2.ZERO, cards)
		assert_int(spots.size()).is_equal(cards)
		for i in cards:
			assert_float(spots[i].length()).is_greater_equal(s.radius + s.bud_radius * PlumBuds.NEAR - 0.5)
			assert_float(absf(spots[i].x)).is_less(CanvasSkill.SCREEN_HALF_W)
			assert_float(spots[i].y).is_between(-PlumBuds.TOP, PlumBuds.LOW)
			for j in i:
				assert_float(spots[i].distance_to(spots[j])).is_greater_equal(s.bud_radius * PlumBuds.APART - 0.5)
	s.radius = 260.0 + 22.0 * 4  # 어려움·지옥의 넷째 장에서도 넷 다 화면 안에 핀다
	assert_int(PlumBuds.pick(c, s, Vector2.ZERO, 4).size()).is_equal(4)
	assert_array([PlumBuds.grown(-1.0), PlumBuds.grown(5.0)]).is_equal([0.0, 1.0])
	assert_bool(SkillArtLayer.lowers(auto_free(PlumBuds.new()))).is_true()


func test_first_bud_opens_on_the_crowd_and_hits_each_foe_once() -> void:
	var c := _ctx()
	var s := _p.hero.kit.counter as PlumBlossomSkill
	var a := _soldier(Vector2(20, s.radius + 90.0))
	var b := _soldier(Vector2(-30, s.radius + 100.0))
	var inside := _soldier(Vector2(0, 150))  # 꽃잎이 부는 길
	var away := _soldier(Vector2(0, -150))
	var hits := {}
	for e: Enemy in _all:
		hits[e] = 0
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[e] += 1)
	var n: PlumBuds = auto_free(PlumBuds.start(c, s, Vector2.ZERO, 1))
	n.set_physics_process(false)
	assert_float(n.spots[0].y).is_greater(s.radius)
	for i in 60:
		n._physics_process(1.0 / 60.0)
	assert_array([hits[a], hits[b], hits[inside], hits[away]]).is_equal([1, 1, 1, 0])
	for z in get_children().filter(func(x: Node) -> bool: return x is DamageZone):
		assert_int((z as DamageZone).damage).is_equal(0)  # 꽃자리는 느림만
		z.free()


## 가지는 꽃 자리마다 하나씩, 서로 다른 마디에서 시작해 꽃 자리에서 끝나고, 그어진 만큼만 그린다.
func test_branches_grow_from_the_big_tree_to_the_flowers() -> void:
	var spots: Array[Vector2] = [Vector2(280, -300), Vector2(-280, 300), Vector2(280, 300), Vector2(-280, -300)]
	var bs := PlumBranch.grow(spots, Vector2(0.4, 300.0), 110.0)
	assert_int(bs.size()).is_equal(4)
	var roots := {}
	for i in 4:
		roots[bs[i].line[0]] = true
		assert_float(bs[i].line[0].length()).is_less(200.0)
		assert_float(bs[i].line[-1].distance_to(spots[i])).is_less(1.0)
	assert_int(roots.size()).is_equal(4)
	var m := PlumBranch.Mesh.new()
	PlumBranch.stroke(m, bs[0].line, 0.0, 20.0, 7.0, 1.0)
	assert_int(m.idx.size()).is_equal(0)
	PlumBranch.stroke(m, bs[0].line, 0.5, 20.0, 7.0, 1.0)
	var half := m.idx.size()
	var whole := PlumBranch.Mesh.new()
	PlumBranch.stroke(whole, bs[0].line, 1.0, 20.0, 7.0, 1.0)
	assert_int(half).is_between(1, whole.idx.size() - 1)
