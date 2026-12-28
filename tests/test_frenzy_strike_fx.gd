extends GdUnitTestSuite
## 광폭 기술의 치는 그림 (34): 시마즈 불칼 자국(FireScar). 겉모습만 — 시뮬에는 없고, 판정 길이·때를 읽기만 한다.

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


func test_no_picture_in_the_sim_and_only_shimazu_warms_it() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var was := GameTime.clock
	GameTime.clock = func() -> float: return 0.0
	var fire := FireScar.thrust(host, _skill(SHIMAZU), Vector2.ZERO, Vector2.DOWN, 340.0, 100.0)
	GameTime.clock = was
	assert_object(fire).is_null()
	assert_object(FxWarmup.flow_shader(_skill(SHIMAZU))).is_same(FireScar.SHADER)
	assert_object(FxWarmup.flow_shader(_skill(WAKI))).is_null()
	for id: String in ["hansan_1592", "noryang_1598"]:  # 시마즈가 나오는 전장에서만 데운다
		var stage := load("res://data/stages/%s.tres" % id)
		assert_bool(FxWarmup.collect([stage])["flow"].has(FireScar.SHADER)).override_failure_message(id).is_equal(id == "noryang_1598")
