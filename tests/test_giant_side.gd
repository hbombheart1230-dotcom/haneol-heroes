extends GdUnitTestSuite
## 거대한 대장 곁 (12-29, GiantSide): 내려앉으면 그림 밖으로 한 번 밀림, 덮인 채 맞으면 바깥으로 (영웅 쪽은 아님).

const ENEMY := preload("res://scenes/enemy.tscn")

var _now := 0.0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderMoves.reset()


func _foe(id: String, at: Vector2, hero: Node2D, root: Node2D) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	e.target = hero
	e.ai_seed = root.get_child_count()
	e.position = at
	root.add_child(e)
	e.set_physics_process(false)
	return e


## [대장, 큰 몸, 영웅]
func _fight(boss: String, at: Vector2) -> Array:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var p := Player.new()
	root.add_child(p)
	p.set_physics_process(false)
	var b := _foe(boss, Vector2(0, -200), p, root)
	var e := _foe("cc_mantis", at, p, root)
	CommanderFormation.has_slot(e, p)
	return [b, e, p]


## 뛰어내리기 예고 한 틱, 그리고 내려앉은 뒤 seconds초.
func _land(w: Array, seconds: float) -> void:
	var b: Enemy = w[0]
	b.attack.data = b.attack.data.duplicate()
	b.attack.data.leap = true
	b.attack.state = EnemyAttack.State.WINDUP
	_step(w)
	b.attack.state = EnemyAttack.State.RECOVER
	for i in roundi(seconds * 60.0):
		_step(w)


func _step(w: Array) -> void:
	_now += 1.0 / 60.0
	CommanderFormation.refresh(get_tree(), w[2])


## 개구리가 내려앉으면 덮인 몸은 짧게 한 번 밀려 난다. 그 뒤로는 안 미끄러지고 피해도 없다.
func test_landing_pushes_out_once() -> void:
	var w := _fight("cc_frog", Vector2(120, -210))
	var e: Enemy = w[1]
	var from := e.global_position
	var hp := e.health.current
	_land(w, 0.3)
	var at := e.global_position
	assert_float(at.distance_to(from)).is_between(40.0, CommanderSpacing.data().push_px + 15.0)
	assert_float(at.x).is_greater(from.x)
	for i in 30:
		_step(w)
	assert_vector(e.global_position).is_equal(at)
	assert_int(e.health.current).is_equal(hp)


## 예고 중인 몸과, 이름에 없는 대장 곁은 그대로.
func test_telling_bodies_and_other_bosses_stay() -> void:
	var w := _fight("cc_frog", Vector2(120, -210))
	(w[1] as Enemy).attack.state = EnemyAttack.State.WINDUP
	_land(w, 0.3)
	assert_vector((w[1] as Enemy).global_position).is_equal(Vector2(120, -210))
	CommanderMoves.reset()
	var o := _fight("boss_general", Vector2(30, -210))
	_land(o, 0.3)
	assert_vector((o[1] as Enemy).global_position).is_equal(Vector2(30, -210))


## 달리는 돌진은 제 길로: 대장이 내려앉아도 밀지 않고 맞은 자세도 안 씌운다 (독립 검토).
func test_charging_bodies_keep_their_run() -> void:
	var w := _fight("cc_frog", Vector2(120, -210))
	var e: Enemy = w[1]
	e.charge_run = ChargeRun.new()
	_land(w, 0.3)
	assert_vector(e.global_position).is_equal(Vector2(120, -210))
	assert_bool(e.has_meta(&"pose")).is_false()
	e.charge_run = null


## 걸어 나가던 쪽을 기억해도, 내려앉을 때는 지금 가까운 쪽으로 밀린다 (대장이 넘어온 뒤, 독립 검토).
func test_landing_forgets_the_walked_way() -> void:
	var w := _fight("cc_frog", Vector2(-120, -210))
	var e: Enemy = w[1]
	GiantSide.keep_way(e, Vector2.RIGHT)
	_land(w, 0.3)
	assert_float(e.global_position.x).is_less(-160.0)


## 밀리는 도중 예고를 시작하면 밀림도 맞은 자세도 거기서 끝난다.
func test_a_tell_ends_the_push() -> void:
	var w := _fight("cc_frog", Vector2(120, -210))
	var e: Enemy = w[1]
	_land(w, 0.05)
	assert_bool(GiantSide.pushing(e)).is_true()
	assert_bool(e.has_meta(&"pose")).is_true()
	e.attack.state = EnemyAttack.State.WINDUP
	_step(w)
	var at := e.global_position
	for i in 10:
		_step(w)
	assert_vector(e.global_position).is_equal(at)
	assert_bool(e.has_meta(&"pose")).is_false()


## 내딛는 걸음으로 와서 덮은 대장도 민다.
func test_a_step_pushes_too() -> void:
	var w := _fight("tsushima_pirate_chief", Vector2(150, -210))
	var e: Enemy = w[1]
	(w[0] as Enemy).set_meta(BossFrameStep.STEP, {"dir": Vector2.RIGHT, "left": 0.0, "last": Vector2.ZERO, "stuck": 0.0, "speed": 1.0})
	_step(w)
	assert_bool(GiantSide.pushing(e)).is_true()
	assert_float(((e.get_meta(GiantSide.PUSHED) as Array)[1] as Vector2).x).is_greater(0.0)


## 때린 쪽과 바깥쪽을 섞되 영웅 쪽으로는 안 간다.
func test_mixed_never_goes_to_the_hero() -> void:
	assert_vector(GiantSide.mixed(Vector2.RIGHT, Vector2.ZERO, Vector2.DOWN)).is_equal(Vector2.ZERO)
	for i in 16:
		for k in 16:
			var hero := Vector2.from_angle(TAU * k / 16.0)
			assert_float(GiantSide.mixed(Vector2.from_angle(TAU * i / 16.0), Vector2.RIGHT, hero).dot(hero)).is_less_equal(0.001)
	assert_float(GiantSide.mixed(Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN).x).is_greater(0.0)  # 개구리 쪽으로 맞아도 바깥으로


## 나가던 쪽을 지킨다: 가까운 쪽이 도중에 바뀌어도 그림 안에서 되돌아서지 않는다.
func test_keeps_the_way_out() -> void:
	var w := _fight("cc_frog", Vector2(20, -210))
	var e: Enemy = w[1]
	var body := DrawnApart.body_of(w[0])
	assert_vector(DrawnApart.way_out(e, Vector2(30, -50), body)).is_equal(Vector2.RIGHT)
	_now += 0.1
	assert_vector(DrawnApart.way_out(e, Vector2(-30, -50), body)).is_equal(Vector2.RIGHT)
	_now += 1.0
	assert_vector(DrawnApart.way_out(e, Vector2(-30, -50), body)).is_equal(Vector2.LEFT)


func test_giants_exist() -> void:
	for id in CommanderSpacing.data().giants:
		assert_bool(ResourceLoader.exists("res://data/enemies/%s.tres" % id)).is_true()


## 덮인 채 치고 쉬는 몸은 일찍부터 걸어 나가 그림 밖에 선다. 친 자세는 잠깐 보인다.
func test_leaves_after_a_strike() -> void:
	var w := _fight("cc_frog", Vector2(120, -210))
	var e: Enemy = w[1]
	e.attack.state = EnemyAttack.State.RECOVER
	e.attack._recover_total = 1.0
	e.attack._timer = 0.95
	assert_vector(CommanderFormation.settle(e)).is_equal(Vector2.ZERO)
	e.attack._timer = 0.75
	for i in 90:
		_now += 1.0 / 60.0
		e.global_position += CommanderFormation.settle(e) / 60.0
	assert_float(DrawnApart.apart(e.global_position - (w[0] as Enemy).global_position, DrawnApart.body_of(e), DrawnApart.body_of(w[0]))).is_greater_equal(1.0)
