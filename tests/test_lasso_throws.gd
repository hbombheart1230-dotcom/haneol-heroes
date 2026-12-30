extends GdUnitTestSuite
## 갈로한이 올가미를 건 채 던지는 돌 (33): 앞길에 하나씩 떨어지고, 멈칫하면 비키고, 맞아도 감긴 것이 그대로고, 걷기만으로 답을 다 할 수 있다.

const DATA := "res://data/combat/pilsal_answer/galohan_lasso.tres"
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0


func _d() -> PilsalAnswerData:
	return load(DATA) as PilsalAnswerData


func _boss(mode: int) -> Enemy:
	var e := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	e.data = load("res://data/enemies/boss_general.tres")
	add_child(e)
	e.set_physics_process(false)
	e.difficulty_mode = mode
	return e


func _hero() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	return p


func test_the_numbers_fit_the_window() -> void:
	var d := _d()
	var t := d.lasso_throw
	assert_float(t.tell).is_greater_equal(0.7)
	assert_float(t.first).is_greater_equal(0.8)
	assert_float(t.fly).is_less(t.tell)
	assert_float(t.damage / 16.0).is_between(0.6, 0.8)
	for mode in 3:
		var n := t.count_at(mode)
		assert_int(n).is_equal([2, 3, 4][mode])
		var last := d.lasso_at + d.lasso_flight + t.first + n * t.tell + (n - 1) * t.gap_at(mode)
		assert_float(last).is_less(d.time_for(mode))
		assert_float(t.gap_at(mode)).is_greater(0.0)  # 한 번에 하나만


## 도는 쪽 앞에, 서 있거나 붙어 있으면 발밑에.
func test_it_falls_ahead_on_the_way_round() -> void:
	var d := _d()
	var t := d.lasso_throw
	var s := PilsalPushPlan.Space.new()
	var hero := Vector2(190, 0)
	for way: float in [1.0, -1.0]:
		var at := PilsalLassoThrows.spot(s, Vector2.ZERO, hero, Vector2(0, 340.0 * way), d, t)
		assert_float(signf(at.angle())).is_equal(way)
		assert_float(at.length()).is_equal_approx(190.0, 0.5)
		assert_float(at.distance_to(hero)).is_greater(t.mark.radius + 60.0)  # 멈칫하면 안 닿는다
	assert_vector(PilsalLassoThrows.spot(s, Vector2.ZERO, hero, Vector2.ZERO, d, t)).is_equal_approx(hero, Vector2.ONE * 0.1)
	assert_vector(PilsalLassoThrows.spot(s, Vector2.ZERO, Vector2(90, 0), Vector2(0, 300), d, t)).is_equal(Vector2(90, 0))


## 앞이 소품이나 전장 밖이면 설 수 있는 데까지 당긴다.
func test_it_never_falls_in_a_prop_or_off_the_field() -> void:
	var d := _d()
	var s := PilsalPushPlan.Space.new()
	s.rocks = PackedVector3Array([Vector3(0, 190, 60)])
	s.area = PackedVector2Array([Vector2(-230, -230), Vector2(230, -230), Vector2(230, 150), Vector2(-230, 150)])
	for deg in range(0, 360, 10):
		var hero := Vector2.from_angle(deg_to_rad(deg)) * 190.0
		if not PilsalLassoAnswer._free(s, hero):
			continue
		for way: float in [1.0, -1.0]:
			var at := PilsalLassoThrows.spot(s, Vector2.ZERO, hero, -hero.orthogonal().normalized() * 390.0 * way, d, d.lasso_throw)
			assert_bool(PilsalLassoAnswer._free(s, at)).override_failure_message("%d %s" % [deg, at]).is_true()


## 순수 걸음: 걸리고 1초 뒤 알아채고 둘레를 돈다. 붉은 원 앞에서만 멈칫. 돌려주는 것 [남은 시간, 맞은 수].
func _walk(speed: float, mode: int, s: PilsalPushPlan.Space, from_deg: float, way: float) -> Array:
	var d := _d()
	var t := d.lasso_throw
	var a := deg_to_rad(from_deg)
	var r := 80.0
	var ring := d.wrap_min_px + 40.0
	var need := deg_to_rad(d.wrap_deg_at(mode))
	var turned := 0.0
	var hits := 0
	var left := t.count_at(mode)
	var next := t.first
	var land := INF
	var at := Vector2.INF
	var now := 0.0
	var total := d.time_for(mode) - d.lasso_at - d.lasso_flight
	var going := Vector2.ZERO
	while now < total:
		now += DT
		var here := Vector2.from_angle(a) * r
		if at.is_finite() and now >= land:
			hits += int(here.distance_to(at) <= t.mark.radius)
			at = Vector2.INF
			next = now + t.gap_at(mode)
		if not at.is_finite() and left > 0 and now >= next:
			left -= 1
			at = PilsalLassoThrows.spot(s, Vector2.ZERO, here, going, d, t)
			land = now + t.tell
		going = Vector2.ZERO
		if now < 1.0:
			continue
		var step := speed * DT
		if r < ring:
			r += step
			going = here.normalized() * speed
			continue
		var to := Vector2.from_angle(a + way * step / r) * r
		if at.is_finite() and here.distance_to(at) > t.mark.radius + 12.0 and to.distance_to(at) <= t.mark.radius + 12.0:
			continue  # 멈칫
		going = (to - here) / DT
		a += way * step / r
		turned += step / r
		if turned >= need:
			return [total - now, hits]
	return [-1.0, hits]


func test_every_hero_can_answer_by_walking() -> void:
	var s := PilsalPushPlan.Space.new()
	for mode in 3:
		for id: String in HEROES:
			var speed := (load("res://data/heroes/%s.tres" % id) as HeroData).move_speed
			for way: float in [1.0, -1.0]:
				var got := _walk(speed, mode, s, 90.0, way)
				print("[lasso-throw] mode %d %s left %.2f hits %d" % [mode, id, got[0], got[1]])
				assert_float(got[0]).override_failure_message("%d %s" % [mode, id]).is_greater_equal([2.0, 1.2, 1.0][mode])
				assert_int(got[1]).is_equal(0)


## 전장 끝·소품이 길 바깥에 붙어 있어도 돌이 길을 막지 않는다.
func test_props_beside_the_path_do_not_trap() -> void:
	var s := PilsalPushPlan.Space.new()
	for i in 8:  # 둘레 바로 밖을 빙 두른 소품
		var c := Vector2.from_angle(TAU * i / 8.0) * 290.0
		s.rocks.append(Vector3(c.x, c.y, 60.0))
	s.area = PackedVector2Array([Vector2(-215, -215), Vector2(215, -215), Vector2(215, 215), Vector2(-215, 215)])
	for mode in 3:
		for deg: float in [0.0, 90.0, 215.0]:
			var got := _walk(342.0, mode, s, deg, 1.0)
			assert_float(got[0]).is_greater(0.3)
			assert_int(got[1]).is_equal(0)


## 진짜 돌: 하나씩만 뜨고, 맞으면 피해만 — 감긴 각도 밀림도 그대로.
func test_a_hit_only_hurts() -> void:
	var e := _boss(2)
	var p := _hero()
	e.target = p
	p.global_position = e.global_position + Vector2(190, 0)
	var a := PilsalLassoAnswer.new()
	a.rule = _d()
	a.latched = true
	a.turned = 1.0
	var t := PilsalLassoThrows.start(e, a.rule, 0.0)
	var hp := p.health.current
	t.tick(e, p, null, a.rule.lasso_throw.first + 0.01)
	assert_bool(t.up).is_true()
	var m := t.mark
	t.tick(e, p, null, 1.0)
	assert_object(t.mark).is_same(m)
	m.set_physics_process(false)
	for i in 60:
		if not m.struck:
			m._physics_process(DT)
	assert_bool(m.hit).is_true()
	assert_int(hp - p.health.current).is_equal(a.rule.lasso_throw.damage)
	t.tick(e, p, null, 1.7)
	assert_bool(t.up).is_false()
	assert_vector(p._recoil_vel).is_equal(Vector2.ZERO)
	assert_bool(p.knock.active()).is_false()
	assert_bool(p.cc_guard.rooted()).is_false()
	assert_float(a.turned).is_equal(1.0)
	t.clear(e)


## 답이 끝나면 떠 있던 돌도 사라지고 맞지 않는다.
func test_the_last_stone_goes_with_the_answer() -> void:
	var e := _boss(0)
	var p := _hero()
	e.target = p
	p.global_position = e.global_position + Vector2(190, 0)
	var t := PilsalLassoThrows.start(e, _d(), 0.0)
	t.tick(e, p, null, 1.0)
	var m := t.mark
	t.clear(e)
	assert_bool(m.is_queued_for_deletion()).is_true()
	assert_bool(m.struck).is_true()
	var hp := p.health.current
	m._physics_process(5.0)
	assert_int(p.health.current).is_equal(hp)
	t.tick(e, p, null, 9.0)
	assert_bool(t.up).is_false()


## 손을 떠난 돌은 원이 터질 때 그 자리에 닿는다.
func test_the_stone_lands_when_the_ring_bursts() -> void:
	assert_float(LassoStoneFx.flown(0.8, 0.42)).is_equal(0.0)
	assert_float(LassoStoneFx.flown(0.0, 0.42)).is_equal(1.0)
	assert_vector(LassoStoneFx.arc(Vector2(5, -90), Vector2(180, 40), 1.0, 90.0)).is_equal_approx(Vector2(180, 40), Vector2.ONE * 0.01)


## 중장이 던지는 돌 하나 (39): 예고 안에 손을 떠나고, 표시 하나에 돌 하나.
func test_a_thrown_stone_flies_inside_the_warning() -> void:
	for path: String in ["res://data/enemies/draw/gwanggaeto_mid/one_stone.tres", "res://data/enemies/draw/manchuria_mid/shaman_stone.tres"]:
		var a := load(path) as EnemyAttackData
		assert_object(a.marks.stone).is_not_null()
		assert_object(a.marks.stone.tex).is_not_null()
		assert_float(a.marks.stone.fly).is_less(a.windup)
		assert_bool(a.marks.stone.bits == null).is_true()  # 깨지는 그림은 표시의 stone_burst 하나
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var e := load("res://scenes/enemy.tscn").instantiate() as Enemy
	e.data = load("res://data/enemies/boss_general.tres")
	world.add_child(e)
	e.set_physics_process(false)
	e.attack.data = load("res://data/enemies/draw/gwanggaeto_mid/one_stone.tres")
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 1.0
	e.attack.target_point = Vector2(200, 0)
	var held := GameTime.clock
	GameTime.clock = Callable()
	var marks := BossMark.spawn(e)
	GameTime.clock = held
	assert_int(marks.size()).is_equal(1)
	assert_int(world.get_children().filter(func(n: Node) -> bool: return n is LassoStoneFx).size()).is_equal(1)


## 바닥 장판의 붓 끝 (39)은 다섯 재질만, 모용희의 얼음은 그대로.
func test_frayed_floor_keeps_the_ice() -> void:
	for id: String in ["mud", "sand", "sand_wet", "leaf_mire", "oil", "snow"]:
		assert_float((load("res://data/vfx/patch/%s.tres" % id) as PatchLookData).fray).is_greater(0.0)
	for f in DirAccess.get_files_at("res://data/vfx/patch"):
		if f.begins_with("ice"):
			assert_float((load("res://data/vfx/patch/" + f) as PatchLookData).fray).is_equal(0.0)
