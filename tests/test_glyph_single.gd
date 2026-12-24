extends GdUnitTestSuite
## 정음진은 겹치지 않는다 (사용자 12-24 "걸린 애 이중으로 안 걸리게 해"): GlyphSingle.
## 재기 줄 [sj-single]: 1초에 맞는 수·피해, single 끔(전)/켬(후).

const SEJONG := preload("res://data/heroes/sejong.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const Lib := preload("res://tests/hero_balance_lib.gd")
const DT := 1.0 / 60.0

var enemies: Array = []


func before_test() -> void:
	enemies = []


func after_test() -> void:
	for n in get_children():
		if n is OrbitGlyphs or n is Projectile:
			n.free()
	BossSim.reset_globals()


func _enemy(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 9999
	e.health.current = 9999
	enemies.append(e)
	return e


func _ctx(at: Vector2, s: JeongeumSkill) -> SkillContext:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SEJONG
	add_child(auto_free(p))
	p.set_physics_process(false)
	p.global_position = at
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.skill = s
	c.enemy_source = func() -> Array: return enemies
	return c


func _skill() -> JeongeumSkill:
	return SEJONG.kit.tap.duplicate() as JeongeumSkill


func _rings() -> Array[OrbitGlyphs]:
	var out: Array[OrbitGlyphs] = []
	for n in get_children():
		if n is OrbitGlyphs and not n.show_only and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		for n in get_children():
			if n is OrbitGlyphs and not n.is_queued_for_deletion():
				n._physics_process(DT)


func test_same_foe_keeps_one_ring_and_renews_time() -> void:
	var s := _skill()
	var foe := _enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	_run(1.5)
	var o := _rings()[0]
	var spot := o.glyph_positions()[0]
	s.cast(c, 0.0)
	assert_int(_rings().size()).is_equal(1)
	assert_object(_rings()[0]).is_same(o)
	assert_vector(o.glyph_positions()[0]).is_equal(spot)  # 돌던 자리 그대로
	assert_float(o.duration - o._age).is_equal_approx(2.5, 0.001)
	assert_float(o.age()).is_equal_approx(0.0, 0.001)
	for e in o.echoes:
		assert_float(e.duration - e._age).is_equal_approx(2.5, 0.001)
	_run(2.4)
	assert_int(_rings().size()).is_equal(1)
	_run(0.2)
	assert_int(_rings().size()).is_equal(0)
	assert_int(foe.health.max - foe.health.current).is_greater(0)


func test_foe_is_hit_once_per_interval_however_often_cast() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	var total := 0
	for i in 4:
		s.cast(c, 0.0)
		_run(0.5)
	for o in _rings():
		total += o.hits
	assert_int(total).is_between(3, 5)  # 2초 / 0.5초


func test_close_ring_fades_and_far_ring_stays() -> void:
	var s := _skill()
	var a := _enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	_run(0.3)
	var first := _rings()[0]
	a.global_position = Vector2(400, 0)
	_enemy(Vector2(340, 0))  # 사이 60 < 110
	s.cast(c, 0.0)
	assert_bool(first.fading).is_true()
	_run(0.2)
	assert_int(_rings().size()).is_equal(1)
	_enemy(Vector2(0, 200))  # 멀리
	s.cast(c, 0.0)
	_run(0.2)
	assert_int(_rings().size()).is_equal(2)


## 적을 따라가다 만난 고리도 하나만 남고, 바뀌는 순간 두 번 맞지 않는다.
func test_rings_that_meet_later_become_one() -> void:
	var s := _skill()
	var a := _enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	var b := _enemy(Vector2(0, 250))
	s.cast(c, 0.0)
	_run(0.3)
	assert_int(_rings().size()).is_equal(2)
	b.global_position = Vector2(300, 60)
	_run(0.3)
	assert_int(_rings().size()).is_equal(1)
	assert_object(_rings()[0].follow).is_same(b)
	assert_bool(is_instance_valid(a)).is_true()


func test_enemy_between_two_rings_is_hit_by_one() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	var far := _enemy(Vector2(100, 200))
	s.cast(c, 0.0)
	assert_int(_rings().size()).is_equal(2)
	assert_float(_rings()[0].global_position.distance_to(_rings()[1].global_position)).is_greater(s.radius)
	var mid := _enemy((_rings()[0].global_position + _rings()[1].global_position) * 0.5)
	var n := [0]
	mid.health.damaged.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: n[0] += 1)
	_run(2.0)
	assert_int(n[0]).is_between(1, 5)
	assert_bool(is_instance_valid(far)).is_true()


## 함께 싸우는 세종과 고른 세종 사이도 같다. 약한 쪽이 이어도 피해는 센 쪽 그대로.
func test_two_sejongs_share_one_ring() -> void:
	var s := _skill()
	var weak := _skill()
	weak.damage = 5
	_enemy(Vector2(300, 0))
	s.cast(_ctx(Vector2.ZERO, s), 0.0)
	_run(0.4)
	weak.cast(_ctx(Vector2(200, 100), weak), 0.0)
	assert_int(_rings().size()).is_equal(1)
	assert_int(_rings()[0].damage).is_equal(s.damage)


func test_burst_letters_leave_on_every_cast() -> void:
	var s := _skill()
	s.burst_glyphs = 28
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	c.projectile_scene = load("res://scenes/projectile.tscn")
	s.cast(c, 0.0)
	s.cast(c, 0.0)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(28)


func test_double_ring_card_picked_later_makes_both() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	s.outer_radius = 190.0
	s.cast(c, 0.0)
	_run(0.2)
	assert_int(_rings().size()).is_equal(2)
	s.cast(c, 0.0)
	assert_int(_rings().size()).is_equal(2)


## 30초 재기: 큰 몸 하나(big) · 0.25초에 고리를 떨치는 대장(commander, BossShake 규칙) · 졸병 여섯(crowd) · 흩어진 열둘(spread). 패 0·6·12장, 씨 셋.
func test_measure(timeout := 1200000) -> void:
	for target: String in ["big", "commander", "crowd", "spread"]:
		for n: int in [0, 6, 12]:
			for on: bool in [false, true]:
				var hits := [0]
				var tap := 0.0
				var all := 0.0
				for sd: int in [11, 12, 13]:
					var rig = await Lib.make(self, "sejong", Lib.Builds.row("sejong", "letter", n), sd, 0.2)
					(rig.caster.kit.tap as JeongeumSkill).single = on
					var f := func(c: Node) -> void:
						if c is OrbitGlyphs:
							c.tree_exiting.connect(func() -> void: hits[0] += c.hits)
					child_entered_tree.connect(f)
					match target:
						"big":
							rig.dummy()
							rig.run(30.0)
						"commander":
							var d: Enemy = rig.dummy()
							rig.run(30.0, func() -> void:
								for o in get_tree().get_nodes_in_group(OrbitGlyphs.GROUP):
									if not o.is_queued_for_deletion() and o.follow == d and o.age() >= 0.25:
										o.shatter())
						"crowd":
							rig.pack()
							rig.run(30.0, rig.refill_pack)
						"spread":
							Lib.spread_pack(rig)
							rig.run(30.0, func() -> void: Lib.spread_refill(rig))
					all += float(rig.total()) / 30.0
					for src: String in rig.tally:
						if src.contains("jeongeum"):
							tap += float(rig.tally[src]) / 30.0
					rig.teardown()
					child_entered_tree.disconnect(f)
				print("[sj-single] %s p%d %s hits/s=%.2f tap_dps=%.1f all_dps=%.1f" % [target, n, "after" if on else "before", hits[0] / 90.0, tap / 3.0, all / 3.0])
	assert_bool(true).is_true()
