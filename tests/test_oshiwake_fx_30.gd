extends GdUnitTestSuite
## 30: 졸병 죽음의 붓 연기 두 가닥 (SmokeWisp) · 오시와케 칼 베기(벤 자국)·밀어내기(PushStrokeFx)·방패벽(PlantHit).

const BOSS := "res://data/enemies/silla_relief_chief.tres"


func _el() -> BossElementSet:
	return (load(BOSS) as EnemyData).attack_fx.element_set()


func _shove() -> EnemyAttackData:
	for t in (load(BOSS) as EnemyData).traits:
		var a := t.get("habit_near_attack") as EnemyAttackData
		if a:
			return a
	return null


func test_soldier_leaves_two_wisps_in_the_same_batch() -> void:
	var k: KillFx = auto_free(KillFx.new(Feedback.feel_data()))
	k.death_burst(Vector2.ZERO, &"smoke")
	assert_int(k._bits.filter(func(b: Dictionary) -> bool: return b["kind"] == "smoke").size()).is_equal(2)


func test_wisp_rises_from_the_ground_and_breaks_from_the_tail() -> void:
	assert_float(SmokeWisp.span(0.0).x).is_equal(0.0)
	assert_float(SmokeWisp.span(0.46).y).is_equal_approx(1.0, 0.001)
	assert_float(SmokeWisp.span(0.9).x).is_greater(0.6)
	var path := SmokeWisp.way(1.8)
	assert_float(SmokeWisp.at(path, 1.0, 0.5, 100.0, 1.0).y).is_less(-50.0)
	assert_vector(SmokeWisp.at(path, 0.0, 0.5, 100.0, 1.0)).is_equal(Vector2.ZERO)
	for i in 11:
		assert_float(SmokeWisp.half(i / 10.0, 1.0, 0.138)).is_less(0.12)  # 가는 가닥 (덩어리 아님)


func test_wisp_mesh_is_well_formed() -> void:
	var b := InkBatch.new()
	for k: float in [0.0, 0.2, 0.6, 0.99]:
		SmokeWisp.add(b, Vector2(10, 10), k, 70.0, 0.12, 1.8, -1.0, Color(0.3, 0.3, 0.4, 0.8))
	assert_int(b.colors.size()).is_equal(b.points.size())
	for i in b.indices:
		assert_int(i).is_less(b.points.size())


func test_each_move_gets_its_own_stroke() -> void:
	var s := _el()
	assert_object(s.cut_for("칼 베기", _shove())).is_not_null()
	assert_object(s.push).is_not_null()
	assert_object(s.plant).is_not_null()
	assert_bool(PushStrokeFx.pushes(_shove())).is_true()
	assert_object(FxWarmup.flow_shader(s.push)).is_same(PushStrokeFx.SHADER)


func test_a_band_that_sweeps_or_does_not_push_is_not_a_shove() -> void:
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.THRUST
	a.length = 300.0
	a.width = 100.0
	assert_bool(PushStrokeFx.pushes(a)).is_false()
	a.push_distance = 100.0
	assert_bool(PushStrokeFx.pushes(a)).is_true()
	a.width = 500.0
	assert_bool(PushStrokeFx.pushes(a)).is_false()


func test_shove_goes_forward_then_dries() -> void:
	var d := _el().push
	assert_float(PushStrokeFx.at_time(d, 0.0).x).is_equal_approx(d.start_k, 0.001)
	assert_float(PushStrokeFx.at_time(d, d.draw).x).is_equal_approx(1.0, 0.001)
	assert_float(PushStrokeFx.at_time(d, d.draw).y).is_equal(0.0)
	assert_float(PushStrokeFx.at_time(d, d.life()).y).is_equal_approx(1.0, 0.001)
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	assert_object(PushStrokeFx.play(world, d, Vector2.ZERO, Vector2(0, 300), 120.0)).is_not_null()


func test_shields_land_with_the_shared_hit() -> void:
	var fx := (load(BOSS) as EnemyData).attack_fx
	assert_object(_el().plant).is_same(load("res://data/vfx/hit/oshiwake_plant.tres"))
	assert_object(BossHitFx.found(fx, "방패벽")).is_same(_el().plant)
	var n: BossHitFx = auto_free(BossHitFx.make(_el().plant))
	add_child(n)
	for i in 4:
		n.hit(Vector2(i * 50, 0), 60.0)
	for l in n.layers():
		assert_int(l.live()).is_equal(4)  # 겹마다 그리기 한 번, 방패가 넷이어도


## 만들어 둔 가닥은 나이 칸마다 하나: 서른이 한꺼번에 쓰러져도 다시 셈하지 않고, 좌우를 뒤집어도 같은 것을 쓴다.
func test_wisps_reuse_their_units() -> void:
	var c := Color(0.2, 0.2, 0.2, 0.8)
	assert_bool(is_same(SmokeWisp.unit(20, 0.12, 1.8, c), SmokeWisp.unit(20, 0.12, 1.8, c))).is_true()
	var one := InkBatch.new()
	SmokeWisp.add(one, Vector2.ZERO, 0.4, 100.0, 0.12, 1.8, 1.0, c)
	var other := InkBatch.new()
	SmokeWisp.add(other, Vector2.ZERO, 0.4, 100.0, 0.12, 1.8, -1.0, c)
	assert_float(one.points[20].x).is_equal_approx(-other.points[20].x, 0.001)
	assert_float(one.points[20].y).is_equal_approx(other.points[20].y, 0.001)


func _count(root: Node, ok: Callable) -> int:
	return root.find_children("*", "", true, false).filter(ok).size()


func _striker(d: EnemyData, sp: EnemySpawner, p: Player) -> Enemy:
	var e := sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = p
	return e


## 진짜 길: 오시와케가 방패를 세우면 흙이 튀고 밀어내면 한 획이 나가지만, 무대 원소를 빌려 쓰는 중장(나무 방패를 세우는 궁수 장)에게는 흙이 없다.
func test_only_the_owner_gets_the_dirt_and_the_shove() -> void:
	var was := Feedback.instance
	var stage := EnemyFxSet.stage_now
	EnemyFxSet.stage_now = _el()
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var fb := Feedback.new()
	fb.fx = FxLayer.new()
	world.add_child(fb.fx)
	world.add_child(fb)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	world.add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 200)
	var sp := EnemySpawner.new()
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	sp.target = p
	world.add_child(sp)
	sp.set_physics_process(false)
	assert_object(Feedback.instance.fx).is_not_null()
	var archer := load("res://data/enemies/silla_archer.tres") as EnemyData
	assert_object(archer.attack_fx.element_set()).is_same(_el())  # 정말 빌려 쓴다
	for own: bool in [false, true]:
		var e := _striker(load(BOSS) if own else archer, sp, p)
		var wall: EnemyAttackData = null
		var all: Array = [e.data.attack]
		all.append_array(e.data.patterns)
		for a: EnemyAttackData in all:
			var x := a
			while x and wall == null:
				wall = x if x.spawn_on_strike else null
				x = x.follow_up
		if wall == null:
			wall = EnemyAttackData.new()
			wall.spawn_on_strike = load("res://data/enemies/silla_boss_shield.tres")
			wall.spawn_cap = 4
		e.attack.target_point = p.global_position
		EnemyActions.plant(e, wall)
		assert_int(_count(world, func(n: Node) -> bool: return n is BossHitFx and (n as BossHitFx).data == _el().plant)).override_failure_message("흙 %s" % own).is_equal(1 if own else 0)
		e.attack.data = _shove()
		e.attack.aim_dir = Vector2.DOWN
		EnemyAttackFx.strike(e)
		assert_int(_count(world, func(n: Node) -> bool: return n is PushStrokeFx)).override_failure_message("밀어내기 %s" % own).is_equal(1 if own else 0)
	EnemyFxSet.stage_now = stage
	Feedback.instance = was
