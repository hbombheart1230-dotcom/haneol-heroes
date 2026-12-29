extends GdUnitTestSuite
## 정음진은 겹치지 않는다 (사용자 12-24 "걸린 애 이중으로 안 걸리게 해"): GlyphSingle.

const SEJONG := preload("res://data/heroes/sejong.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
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


## 넓게를 고른 고리 (GlyphOpen, 30): 안쪽 빈자리의 적은 쓸 때마다 한 번씩만 맞는다 (이어 쓴 고리도). 0장 고리에는 없다.
func test_wide_ring_hits_the_inside_once_per_cast() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var inside := _enemy(Vector2(300, 110))
	var c := _ctx(Vector2.ZERO, s)
	s.vfx_level = SkillRows.level_for(4, 0)
	s.radius = 283.0
	var n := [0]
	inside.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: n[0] += 1)
	s.cast(c, 0.0)
	_run(1.5)
	assert_int(n[0]).is_equal(1)
	s.cast(c, 0.0)
	_run(1.0)
	assert_int(n[0]).is_equal(2)
	var bare := _skill()
	bare.cast(_ctx(Vector2(5000, 0), bare), 0.0)
	assert_float(_rings()[-1].open_time).is_equal(0.0)


## 넓게 4장 고리가 옆 졸병에 걸려도 안쪽의 대장은 0장만큼 맞는다 (쓰러진 대장 옆에 걸릴 때 26 → 6이던 것, 31). 졸병은 쓸 때마다 한 번 그대로.
func test_wide_ring_on_a_neighbour_still_hits_the_boss_inside() -> void:
	var got := []
	for cards: int in [0, 4]:
		var at := Vector2(0, 4000.0 * cards)
		var s := _skill()
		if cards > 0:
			s.vfx_level = SkillRows.level_for(cards, 0)
			s.radius = 283.0
		_enemy(at + Vector2(300, 0))
		var big := _enemy(at + Vector2(300, 110))
		big.data = SOLDIER.duplicate()
		big.data.is_boss = true
		big.set_meta(BossBreak.UNTIL, INF)  # 쓰러진 (휘청) 대장: 평소의 대장은 옆 고리를 0.25초 뒤 떨친다 (BossShake.spent, 37)
		var n := [0]
		big.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: n[0] += 1)
		s.cast(_ctx(at, s), 0.0)
		_run(2.0)
		got.append(n[0])
	assert_int(got[0]).is_greater(1)  # 견줄 값이 있다
	assert_int(got[1]).is_between(got[0] - 1, got[0] + 1)


func test_rings_that_would_overlap_become_one() -> void:
	var s := _skill()
	var a := _enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	_run(0.3)
	var first := _rings()[0]
	a.global_position = Vector2(400, 0)
	_enemy(Vector2(150, 0))  # 사이 250: 가운데 고리는 안 닿지만 바깥 글자 줄이 겹쳐 보인다
	s.cast(c, 0.0)
	assert_bool(first.fading).is_true()
	_run(0.2)
	assert_int(_rings().size()).is_equal(1)
	c.player.global_position = Vector2(-300, 0)
	_enemy(Vector2(-300, 60))  # 멀리 (사이 450쯤)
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


## 겹 고리의 안팎이 닿는 자리의 적도 한 고리에만 (pair_free 끔).
func test_enemy_between_the_pair_is_hit_by_one() -> void:
	var s := _skill()
	s.outer_radius = 190.0
	s.pair_free = false
	_enemy(Vector2(300, 0))
	s.cast(_ctx(Vector2.ZERO, s), 0.0)
	var mid := _enemy(Vector2(300, 150))
	_run(2.0)
	assert_int(mid.health.max - mid.health.current).is_between(s.damage, s.damage * 5)  # 2초 / 0.5초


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


## 두 겹 고리 패 (메인 12-24): 한 번 쓴 안팎 두 고리는 서로 예외, 가운데 적은 그래도 한 번만.
func test_double_ring_card_still_pays() -> void:
	assert_bool((SEJONG.kit.tap as JeongeumSkill).single and (SEJONG.kit.tap as JeongeumSkill).pair_free).is_true()
	var lost := {}
	for free: bool in [false, true]:
		enemies = []
		var s := _skill()
		s.outer_radius = 190.0
		s.pair_free = free
		var core := _enemy(Vector2(300, 0))
		s.cast(_ctx(Vector2.ZERO, s), 0.0)
		var mid := _enemy(Vector2(300, 150))
		_run(2.0)
		lost[free] = [core.health.max - core.health.current, mid.health.max - mid.health.current]
		for o in _rings():
			o.shatter()
	assert_int(lost[true][1]).is_greater(lost[false][1])
	assert_int(lost[true][0]).is_equal(lost[false][0])


## 고리가 도는 동안 스물여덟 자를 골라도 다음 쓰기부터 나간다 (독립 검토 12-24).
func test_burst_card_picked_while_the_ring_turns() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	c.projectile_scene = load("res://scenes/projectile.tscn")
	s.cast(c, 0.0)
	s.burst_glyphs = 28
	s.cast(c, 0.0)
	assert_int(_rings().size()).is_equal(1)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(28)


## 겹침 상한으로 물러나는 고리도 0.15초 안에 스러지고, 그 고리가 방금 친 적을 새 고리가 곧바로 또 치지 않는다 (독립 검토 12-24).
func test_trimmed_ring_hands_over_its_hits() -> void:
	var s := _skill()
	s.max_rings = 1
	var a := _enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	_run(DT)
	var hurt := a.health.max - a.health.current
	assert_int(hurt).is_greater(0)
	var old := _rings()[0]
	_enemy(Vector2(250, 0))
	s.cast(c, 0.0)
	assert_bool(old.fading).is_true()
	_run(0.3)
	assert_int(_rings().size()).is_equal(1)
	assert_int(a.health.max - a.health.current).is_equal(hurt)


## 고리가 도는 동안 많이 패를 골라도 이어 쓸 때 물결이 보인다. 넓게와 함께면 큰 글자 줄과 물결이 같이, 판정 고리는 그대로 하나 (31).
func test_many_card_picked_while_the_ring_turns_shows_the_wave() -> void:
	var s := _skill()
	_enemy(Vector2(300, 0))
	var c := _ctx(Vector2.ZERO, s)
	s.cast(c, 0.0)
	_run(0.5)
	var o := _rings()[0]
	var edge := GlyphSingle.drawn_edge(o)
	var waves := func(x: OrbitGlyphs) -> int: return x.echoes.filter(func(e: OrbitGlyphs) -> bool: return e.wave_r > 0.0).size()
	assert_int(waves.call(o)).is_equal(0)
	s.vfx_level = SkillRows.pack(1, 0, 1)
	s.cast(c, 0.0)
	assert_object(_rings()[0]).is_same(o)
	assert_int(waves.call(o)).is_equal(1)
	s.vfx_level = SkillRows.pack(1, 1, 1)
	s.cast(c, 0.0)
	_run(0.1)
	assert_int(_rings().size()).is_equal(1)
	assert_int(waves.call(o)).is_equal(1)
	assert_int(o.echoes.size()).is_equal(2)
	assert_float(GlyphSingle.drawn_edge(o)).is_equal_approx(edge, 0.01)
