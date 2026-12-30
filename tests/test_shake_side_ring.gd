extends GdUnitTestSuite
## 옆 고리 떨치기 (BossShake.spent, 37): 옆 졸병에게 건 정음진은 대장·중장을 shake_delay초까지만 친다. 고리는 안 깨지고 졸병은 끝까지 맞는다.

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


## tier: 0 졸병 · 1 정예 (이름만 센 적, boss_feel 없음) · 2 중장 · 3 대장
func _enemy(pos: Vector2, tier: int = 0) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER.duplicate()
	if tier == 1:
		e.data.max_hp = 900
	elif tier == 2:
		e.data.boss_feel = BossFeelData.new()
	elif tier == 3:
		e.data.is_boss = true
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	if e.poise:
		e.poise.gauge_max = 1.0e9  # 시험 중에 저절로 휘청이지 않게 (휘청이면 옆 고리를 다시 맞는다)
	enemies.append(e)
	return e


func _cast(at: Vector2, s: JeongeumSkill) -> SkillContext:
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
	s.cast(c, 0.0)
	return c


func _ring() -> OrbitGlyphs:
	for n in get_children():
		if n is OrbitGlyphs and not n.show_only and not n.is_queued_for_deletion():
			return n
	return null


func _count(e: Enemy) -> Array:
	var n := [0]
	e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: n[0] += 1)
	return n


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		for n in get_children():
			if (n is OrbitGlyphs or n is GlyphWideBand) and not n.is_queued_for_deletion():
				n._physics_process(DT)


func _skill(wide: bool, gap: float = 0.1) -> JeongeumSkill:
	var s := SEJONG.kit.tap.duplicate() as JeongeumSkill
	s.hit_interval = gap
	if wide:
		s.vfx_level = SkillRows.level_for(4, 0)
		s.radius = 283.0
	return s


## 대장·중장은 0.25초 뒤부터 안 맞고, 씌운 졸병은 끝까지 맞는다. 정예는 졸병처럼. 고리는 그대로 (0장·넓게 4장).
func test_side_ring_stops_on_captains_only() -> void:
	for wide: bool in [false, true]:
		for tier: int in [1, 2, 3]:
			var at := Vector2(6000.0 * tier, 6000.0 if wide else 0.0)
			var grunt := _enemy(at + Vector2(300, 0))
			var big := _enemy(at + Vector2(300, 110), tier)
			var g := _count(grunt)
			var b := _count(big)
			_cast(at, _skill(wide))
			var o := _ring()
			_run(0.5)
			var early := int(b[0])
			var early_g := int(g[0])
			_run(1.5)
			var why := "넓게 %s 급 %d" % [wide, tier]
			assert_bool(is_instance_valid(o) and not o.is_queued_for_deletion()).override_failure_message("고리가 깨짐 " + why).is_true()
			assert_int(g[0]).override_failure_message("졸병이 덜 맞음 " + why).is_greater(early_g + 10)
			if tier == 1:
				if not wide:  # 넓게의 빈 속은 졸병·정예를 한 번만 친다 (원래 규칙)
					assert_int(b[0]).override_failure_message(why).is_greater(early)
			else:
				assert_int(early).override_failure_message(why).is_between(1, 4)
				assert_int(b[0]).override_failure_message(why).is_equal(early)
			o.free()
			enemies.clear()


## 휘청 동안은 끝까지 맞고, 휘청이 끝나면 멎는다.
func test_a_staggered_boss_keeps_taking_it() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	_enemy(Vector2(300, 0))
	var big := _enemy(Vector2(300, 110), 3)
	var b := _count(big)
	big.set_meta(BossBreak.UNTIL, 100.0)
	_cast(Vector2.ZERO, _skill(true))
	_run(1.0)
	assert_int(b[0]).is_greater(6)
	now[0] = 101.0
	_run(0.4)
	var after := int(b[0])
	_run(0.8)
	assert_int(b[0]).is_equal(after)


## 고리를 이어 주면 (같은 졸병에게 다시) 대장도 새로 센다.
func test_a_renewed_ring_counts_again() -> void:
	_enemy(Vector2(300, 0))
	var big := _enemy(Vector2(300, 110), 3)
	var b := _count(big)
	var s := _skill(true)
	var c := _cast(Vector2.ZERO, s)
	var o := _ring()
	_run(1.0)
	var first := int(b[0])
	_run(0.5)
	assert_int(b[0]).is_equal(first)
	GlyphSingle.renew(o, s, c)  # 다시 쓰면 겨눔이 대장으로 옮겨 새 고리가 되므로, 잇는 길을 바로 부른다
	_run(0.5)
	var second := int(b[0])
	assert_int(second).is_greater(first)
	_run(0.5)
	assert_int(b[0]).is_equal(second)


## 멎은 옆 고리가 '방금 침'으로 남아, 대장에게 바로 건 다른 고리를 막지 않는다 (GlyphSingle.busy).
func test_a_spent_ring_does_not_block_another() -> void:
	_enemy(Vector2(300, 0))
	var big := _enemy(Vector2(300, 110), 3)
	_cast(Vector2.ZERO, _skill(true, 0.5))
	var o := _ring()
	_run(1.0)
	var id := big.get_instance_id()
	assert_bool(o._last_hit.has(id)).is_false()
	var other := OrbitGlyphs.new()
	other.single = true
	other.hit_interval = 0.5
	add_child(other)
	assert_bool(GlyphSingle.busy(other, id)).is_false()


## 영웅 몸을 따라다니는 고리와 대장에게 걸린 고리는 이 규칙 밖 (걸린 고리는 tick이 깬다).
func test_hero_and_own_rings_are_left_alone() -> void:
	var big := _enemy(Vector2.ZERO, 3)
	var hero: Player = auto_free(Player.new())
	for on: Node2D in [hero, big]:
		var o: OrbitGlyphs = auto_free(OrbitGlyphs.new())
		o.follow = on
		for age: float in [0.0, 1.0, 2.0]:
			o._age = age
			assert_bool(BossShake.spent(o, big)).is_false()


## 진짜 넓게 4장 (바깥 띠): 떨치는 거리 밖 230px의 대장은 띠에도 0.25초까지만 맞고, 같은 거리의 졸병은 계속. 떨치기(tick)가 돌아도 고리는 남는다.
func test_the_wide_band_stops_on_the_boss_but_not_on_grunts() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	_enemy(Vector2(300, 0))
	var g := _count(_enemy(Vector2(300, -230)))
	var big := _enemy(Vector2(300, 230), 3)
	var b := _count(big)
	var s := _skill(true)
	s.radius = SEJONG.kit.tap.radius
	s.wide_px = 96.0
	_cast(Vector2.ZERO, s)
	var o := _ring()
	var early := [0, 0]
	for i in 120:
		_run(DT)
		now[0] += DT
		BossShake.tick(big)
		if i == 44:
			early = [b[0], g[0]]
	assert_bool(is_instance_valid(o) and not o.is_queued_for_deletion()).is_true()
	assert_int(early[0]).is_between(1, 4)
	assert_int(b[0]).is_equal(early[0])
	assert_int(g[0]).is_greater(int(early[1]) + 3)


## 되울림 (정음진 큰 변형): 옆 졸병이 맞은 자리에서 울려도, 고리를 떨쳐 낸 대장·중장은 안 맞고 졸병은 맞는다. 고리가 끝난 뒤 남은 것도 같다 (38).
func test_the_echo_stops_with_its_ring() -> void:
	for tier: int in [2, 3]:
		var at := Vector2(6000.0 * tier, 0)
		var grunt := _enemy(at + Vector2(300, 0))
		var big := _enemy(at + Vector2(300, 110), tier)
		var s := _skill(false)
		s.echo_hits = 1
		s.glyph_hit_radius = 200.0
		s.echo_push = 0.0
		_cast(at, s)
		var o := _ring()
		var fx := o.echo
		_run(0.1)
		var b := _count(big)
		var g := _count(grunt)
		fx._strike(grunt.global_position, "ㄱ")
		assert_int(b[0]).override_failure_message("떨쳐 내기 전에는 맞는다 급 %d" % tier).is_equal(1)
		_run(0.5)
		b[0] = 0
		g[0] = 0
		fx._strike(grunt.global_position, "ㄱ")
		assert_int(b[0]).override_failure_message("떨쳐 낸 뒤 급 %d" % tier).is_equal(0)
		assert_int(g[0]).is_equal(1)
		o.free()
		fx._strike(grunt.global_position, "ㄱ")
		assert_int(b[0]).override_failure_message("고리가 끝난 뒤 급 %d" % tier).is_equal(0)
		assert_int(g[0]).is_equal(2)
		big.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 100.0)
		fx._strike(grunt.global_position, "ㄱ")
		assert_int(b[0]).override_failure_message("휘청 동안은 맞는다 급 %d" % tier).is_equal(1)
		fx.free()
		enemies.clear()


## 되울림이 먼저 친 대장은 되울림끼리만 0.25초를 센다 (고리의 첫 타를 빼앗지 않는다). 막 맞은 채 고리가 끝나면 남은 시간을 이어 잰다 (38 검토).
func test_the_echo_counts_on_its_own_clock() -> void:
	var at := Vector2(30000, 0)
	var grunt := _enemy(at + Vector2(300, 0))
	var big := _enemy(at + Vector2(300, 110), 2)
	var s := _skill(false)
	s.echo_hits = 1
	s.glyph_hit_radius = 200.0
	s.echo_push = 0.0
	_cast(at, s)
	var o := _ring()
	var fx := o.echo
	var b := _count(big)
	fx._strike(grunt.global_position, "ㄱ")
	assert_int(b[0]).is_equal(1)
	assert_bool((o.get_meta(BossShake.SPENT, {}) as Dictionary).has(big.get_instance_id())).override_failure_message("고리의 시계를 켜지 않는다").is_false()
	fx._age += 0.3
	fx._strike(grunt.global_position, "ㄱ")
	assert_int(b[0]).override_failure_message("되울림끼리도 0.25초까지").is_equal(1)
	o.set_meta(BossShake.SPENT, {big.get_instance_id(): [o.born, o._age - 0.1]})  # 0.1초 전에 고리가 처음 쳤다
	o.free()
	fx._strike(grunt.global_position, "ㄱ")
	assert_int(b[0]).override_failure_message("끝날 때 아직 0.1초: 맞는다").is_equal(2)
	fx._age += 0.2
	fx._strike(grunt.global_position, "ㄱ")
	assert_int(b[0]).override_failure_message("끝난 뒤에도 시간이 간다").is_equal(2)
	fx.free()
	enemies.clear()
