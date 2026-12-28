extends GdUnitTestSuite
## 광폭 기술의 치는 그림 (34): 시마즈 불칼 자국(FireScar)과 와키자카 바람 창(GaleThrust). 겉모습만 — 시뮬에는 없고, 판정 길이·때를 읽기만 한다.

const WAKI := "res://data/enemies/waegun_commander.tres"
const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"

var _was: Feedback


func after_test() -> void:
	if _was:
		Feedback.instance = _was
		_was = null


func _skill(path: String) -> BossFrenzySkillData:
	return (load(path) as EnemyData).boss_feel.frenzy_skill


func _boss(path: String) -> Enemy:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	_was = Feedback.instance
	var fb := Feedback.new()
	fb.fx = FxLayer.new()
	world.add_child(fb.fx)
	world.add_child(fb)
	var sp := EnemySpawner.new()
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	world.add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 200)
	sp.target = p
	world.add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load(path) as EnemyData, Vector2.ZERO)
	e.set_physics_process(false)
	var a := _skill(path).attack.duplicate() as EnemyAttackData
	a.set_meta(BossFrenzySkill.MARK, 0)
	e.attack.data = a
	e.attack.aim_dir = Vector2.DOWN
	return e


func _laid(e: Enemy, kind: Script) -> Array[Node]:
	return e.get_parent().get_children().filter(func(n: Node) -> bool: return is_instance_of(n, kind))


## 찌른 자리는 몸 쪽도 끝도 한 점, 가장 굵은 데는 앞쪽 절반 안. 칼끝은 늦지 않게 끝에 닿는다.
func test_the_stab_ends_in_one_point() -> void:
	assert_float(FireScar.point(0.0)).is_equal_approx(0.0, 0.001)
	assert_float(FireScar.point(1.0)).is_equal_approx(0.0, 0.001)
	assert_float(FireScar.point(0.3)).is_greater(0.95)
	assert_float(FireScar.point(0.9)).is_less(0.25)
	assert_float(FireScar.when(1.0, FireScar.DRAW.x)).is_less_equal(FireScar.DRAW.x)
	assert_float(FireScar.when(0.4, 0.1)).is_less(FireScar.when(0.8, 0.1))


## 어느 쪽으로 찔러도 자국은 판정 띠의 길이와 반 너비를 넘지 않는다.
func test_the_scar_stays_in_the_lane() -> void:
	for way: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2(1, -1).normalized()]:
		var host: Node2D = auto_free(Node2D.new())
		add_child(host)
		var fx := FireScar.thrust(host, _skill(SHIMAZU), Vector2.ZERO, way, 340.0, 100.0)
		for i in fx._pts.size():
			assert_float(fx._pts[i].dot(way)).is_between(-0.01, 340.01)
			assert_float(fx._side[i].length()).is_less_equal(50.01)
		for r in fx._rows:
			assert_float(absf((r["at"] as Vector2).dot(way.orthogonal()))).is_less_equal(50.0)


func test_shimazu_burns_the_lane_and_the_fan() -> void:
	var e := _boss(SHIMAZU)
	assert_bool(BossFrenzySkillFx.strike(e)).is_true()
	assert_int(_laid(e, FireScar).size()).is_equal(1)
	var wide := e.attack.data.follow_up.duplicate() as EnemyAttackData
	wide.set_meta(BossFrenzySkill.MARK, 1)
	e.attack.data = wide
	assert_bool(BossFrenzySkillFx.strike(e)).is_true()
	assert_int(_laid(e, FireScar).size()).is_equal(2)


## 와키: 예고 끝 gale_lead초에만, 예고 하나에 한 번 당긴다. 치면 띠 길이의 바람 창 하나.
func test_waki_draws_the_wind_once_then_looses_it() -> void:
	var e := _boss(WAKI)
	var k := _skill(WAKI)
	var run := BossFrenzySkill.new()
	run.boss = e
	run.data = k
	run.state = BossFrenzySkill.State.RUN
	run.first = false
	var a := e.attack
	a.state = EnemyAttack.State.WINDUP
	a._timer = k.gale_lead + 0.2
	run._tick(0.0)
	assert_int(_laid(e, GaleThrust).size()).is_equal(0)
	a._timer = k.gale_lead - 0.01
	run._tick(0.0)
	run._tick(0.0)
	assert_int(_laid(e, GaleThrust).size()).is_equal(1)
	var pull := _laid(e, GaleThrust)[0] as GaleThrust
	assert_float(pull._t).is_less(0.0)
	assert_bool(BossFrenzySkillFx.strike(e)).is_true()
	var all := _laid(e, GaleThrust)
	assert_int(all.size()).is_equal(2)
	var spear := (all[0] if all[1] == pull else all[1]) as GaleThrust
	assert_vector(spear._mat.get_shader_parameter("size")).is_equal_approx(Vector2(a.data.length, a.data.width * 0.5), Vector2(0.01, 0.01))


## 예고가 끊기면 당긴 바람은 놓이지 않고 그 자리에서 곧 사라진다.
func test_a_broken_wind_up_lets_the_wind_go() -> void:
	var e := _boss(WAKI)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 0.4
	var pull := GaleThrust.draw_in(e, _skill(WAKI))
	pull.set_process(false)
	pull._process(0.01)
	assert_bool(pull.is_queued_for_deletion()).is_false()
	var was := pull._t
	e.attack.state = EnemyAttack.State.READY
	for i in roundi(GaleThrust.LET_GO * 60.0) + 2:
		pull._process(1.0 / 60.0)
	assert_float(pull._t).is_equal_approx(was, 0.0001)  # 친 것처럼 앞으로 놓이지 않는다
	assert_bool(pull.is_queued_for_deletion()).is_true()


func test_no_picture_in_the_sim_and_both_are_warmed() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var was := GameTime.clock
	GameTime.clock = func() -> float: return 0.0
	var fire := FireScar.thrust(host, _skill(SHIMAZU), Vector2.ZERO, Vector2.DOWN, 340.0, 100.0)
	var wind := GaleThrust.loose(host, _skill(WAKI), Vector2.ZERO, Vector2.DOWN, 460.0, 110.0)
	GameTime.clock = was
	assert_object(fire).is_null()
	assert_object(wind).is_null()
	assert_object(FxWarmup.flow_shader(_skill(SHIMAZU))).is_same(FireScar.SHADER)
	assert_object(FxWarmup.flow_shader(_skill(WAKI))).is_same(GaleThrust.SHADER)
