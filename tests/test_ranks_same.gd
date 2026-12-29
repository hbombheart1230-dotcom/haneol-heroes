extends GdUnitTestSuite
## 빨라진 대장전 자리 셈이 처음 꼴 (ranks_reference.gd)과 한 끗도 안 다르다 (37 셈 값 줄이기). 판마다 틱마다 견주기는 tools/sim/ranks_live_run.gd의 HH_RL_TRACE.

const OLD := preload("res://tests/ranks_reference.gd")
const HALF := Vector2(330, 587)
const TIMES := 4000

var _rng := RandomNumberGenerator.new()
var _d: CommanderSpacingData


func before_test() -> void:
	_rng.seed = 37
	_d = CommanderSpacing.data()


func _at(r: float) -> Vector2:
	return Vector2(_rng.randf_range(-r, r), _rng.randf_range(-r, r))


## 실제 몸 크기 (작은 정예에서 398×696 두목까지).
func _body() -> Vector3:
	var all: Array = _d.bodies.values()
	var b: Vector4 = all[_rng.randi() % all.size()]
	return Vector3(b.x, b.y, b.z) / maxf(b.w, 0.01) * _rng.randf_range(0.9, 1.2)


## 벽: 한쪽이 막힌 데서도.
func _wall() -> Callable:
	var n := Vector2.from_angle(_rng.randf() * TAU)
	var far := _rng.randf_range(40.0, 700.0)
	return func(q: Vector2) -> bool: return q.dot(n) < far


func test_pairs() -> void:
	for i in TIMES:
		var a := _body()
		var b := _body()
		var off := _at(500.0)
		var v := _at(300.0)
		var to := _at(500.0)
		var room := _rng.randf_range(0.85, 1.3)
		assert_bool(DrawnApart.apart(off, a, b) == OLD.apart(off, a, b)
			and DrawnApart.push(off, a, b, i % 2 == 0, room) == OLD.push(off, a, b, i % 2 == 0, room)
			and DrawnApart.around(off, to, v, a, b, _d.rank_look, room) == OLD.around(off, to, v, a, b, _d.rank_look, room)
			and DrawnApart.meets(off, v, a, b, _d.rank_look) == OLD.meets(off, v, a, b, _d.rank_look)).override_failure_message("짝 셈 %d번째" % i).is_true()


func test_places() -> void:
	for i in 600:
		var boss := _at(320.0)
		var axis := boss.normalized()
		var open := _wall()
		var new := [[boss, _body()]]
		var old := new.duplicate(true)
		for k in 4:
			var ring := _rng.randf_range(150.0, 260.0)
			var ask := [_body(), -1.0 if k % 2 == 0 else 1.0, _d.rank_side_deg, ring, INF if k < 3 else ring]
			assert_bool(DrawnApart.place(axis, ask, new, HALF, _d, open, _d.rank_room) == OLD.place(axis, ask, old, HALF, _d, open, _d.rank_room)).override_failure_message("자리 %d-%d" % [i, k]).is_true()
		assert_bool(new == old).is_true()


func test_strike_spot() -> void:
	for i in 1000:
		var boss := _at(320.0)
		var others := [[_at(300.0), _body()], [_at(300.0), _body()]]
		var a := [_at(420.0), boss, boss.normalized(), _body(), _body(), _rng.randf_range(150.0, 480.0), others, _wall(), _at(200.0) if i % 2 == 0 else Vector2.INF, _d]
		assert_bool(RanksStrike.spot.callv(a) == OLD.spot.callv(a)).override_failure_message("칠 자리 %d번째" % i).is_true()


func test_path() -> void:
	for i in TIMES:
		var mine := _body()
		var a := [_at(420.0), _at(300.0), _at(320.0), OLD.box(mine, _body()) * _rng.randf_range(0.9, 1.05), _wall()]
		assert_bool(RanksPath.find.callv(a) == OLD.find.callv(a)).override_failure_message("길 %d번째" % i).is_true()


## 같은 시각에 몸이 바로 지워져도 (queue_free가 아니라 free) 목록에 남지 않는다: refresh는 roster만 본다.
func test_freed_in_the_same_tick() -> void:
	EnemyAttack.clock = func() -> float: return 50.0
	CommanderMoves.reset()
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var p := Player.new()
	root.add_child(p)
	p.set_physics_process(false)
	var who: Array[Enemy] = []
	for id: String in ["waegun_commander", "waegun_elite", "waegun_heavy"]:
		var e := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
		e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
		e.target = p
		e.position = Vector2(100 + who.size() * 90, 0)
		root.add_child(e)
		e.set_physics_process(false)
		who.append(e)
	CommanderFormation.refresh(get_tree(), p)
	assert_int(CommanderFormation.bodies.size()).is_equal(3)
	who[1].free()
	CommanderFormation.refresh(get_tree(), p)
	assert_int(CommanderFormation.bodies.size()).is_equal(2)
	assert_bool(CommanderFormation.bodies.all(func(e: Variant) -> bool: return is_instance_valid(e))).is_true()
	EnemyAttack.clock = Callable()
	CommanderMoves.reset()
