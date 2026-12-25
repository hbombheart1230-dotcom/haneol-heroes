extends GdUnitTestSuite
## 해시계 넓게 = 바늘 뒤 먹 그늘 (32, SundialFan): 장마다 넓고, 지나는 적을 한 번만 더 치고, 바늘과 함께 끝난다.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0

var _all: Array = []


func _ctx() -> SkillContext:
	var p := Player.new()
	p.hero = SJ.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	p.facing = Vector2.RIGHT
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.hit_stop_enabled = false
	_all = []
	c.enemy_source = func() -> Array: return _all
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


func test_no_card_no_fan_and_each_card_is_wider() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.counter as SundialSkill
	var none: Array[Enemy] = []
	assert_object(SundialFan.start(c, s, Vector2.ZERO, none, 1, 0)).is_null()
	var last := 0.0
	for cards in [1, 2, 3, 4]:
		var z: SundialFan = auto_free(SundialFan.start(c, s, Vector2.ZERO, none, 1, cards))
		assert_float(z.width()).is_greater(last)
		assert_float(z.width()).is_less(PI)
		last = z.width()


func test_fan_hits_each_passed_foe_once_even_over_more_turns() -> void:
	for turns in [1, 3]:
		var c := _ctx()
		var s := c.player.hero.kit.counter as SundialSkill
		c.skill = s
		var near: Array[Enemy] = [_soldier(Vector2(150, 0)), _soldier(Vector2(0, 150)), _soldier(Vector2(-150, 0)), _soldier(Vector2(100, -100))]
		var out := _soldier(Vector2(s.radius + 200.0, 0))
		var hits := {}
		for e: Enemy in _all:
			hits[e] = 0
			e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[e] += 1)
		var z := SundialFan.start(c, s, Vector2.ZERO, near, turns, 2)
		z.set_physics_process(false)
		var life := z.duration
		z._physics_process(DT)
		assert_int(hits[near[2]]).is_equal(0)  # 반대쪽은 아직 안 지났다
		for i in ceili(life / DT):
			z._physics_process(DT)
		assert_array(near.map(func(e: Enemy) -> int: return hits[e])).is_equal([1, 1, 1, 1])
		assert_int(hits[out]).is_equal(0)
		assert_bool(z.is_queued_for_deletion()).is_true()
