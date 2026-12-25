extends GdUnitTestSuite
## 해시계 넓게 = 판이 커지고, 깨질 때 판 위의 적을 바깥으로 한 번 더 친다 (32, SundialBreak).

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


func _soldier(at: Vector2, data := "waegun_soldier") -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/%s.tres" % data)
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 99999
	e.health.current = 99999
	_all.append(e)
	return e


func test_no_card_no_break() -> void:
	var c := _ctx()
	var none: Array[Enemy] = []
	assert_object(SundialBreak.start(c, c.player.hero.kit.counter as SundialSkill, Vector2.ZERO, none, 1, 0)).is_null()


func test_break_hits_each_foe_on_the_plate_once_after_the_last_turn() -> void:
	for turns: int in [1, 3]:
		var c := _ctx()
		var s := c.player.hero.kit.counter as SundialSkill
		c.skill = s
		var on: Array[Enemy] = [_soldier(Vector2(150, 0)), _soldier(Vector2(-150, 60), "heavy")]
		var out := _soldier(Vector2(s.radius + 200.0, 0))
		var big: Array[Enemy] = [_soldier(Vector2(60, 60), "boss_general"), _soldier(Vector2(-60, 60), "waegun_commander")]
		var rim := _soldier(Vector2(0, s.radius - 4.0))
		on[0]._damage_mult = 2.0
		var d := SundialBreak.start(c, s, Vector2.ZERO, on, turns, 2)
		on[0]._damage_mult = 1.0
		d.set_physics_process(false)
		var wait := s.vfx_impact.piece_sweep * turns
		for i in floori(wait / DT):
			d.tick(DT)
		assert_int(on[0].health.current).is_equal(99999)  # 바늘이 도는 동안은 치지 않는다
		for i in 10:
			d.tick(DT)
		assert_int(99999 - on[0].health.current).is_equal(roundi(s.damage * s.break_share * 2 * 2.0))
		assert_int(99999 - on[1].health.current).is_equal(roundi(s.damage * s.break_share * 2))
		for e: Enemy in [out, big[0], big[1]]:
			assert_int(e.health.current).is_equal(99999)
		assert_int(rim.health.current).is_less(99999)
		var plain := _soldier(Vector2(0, s.radius + 400.0))  # 여느 기술 타를 맞은 졸병
		c.hit(plain, 1, false)
		for e: Enemy in [on[0], rim]:  # 제자리에서 크게 움찔만 (유성·성좌진으로 이어 치게)
			assert_bool(e.launch.active()).is_false()
			assert_float(e.reaction._k).is_equal_approx(plain.reaction._k * s.break_flinch, 0.001)
