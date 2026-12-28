extends GdUnitTestSuite
## 대형 밖에서 쏘는 졸병의 차례 (ShotTurns, 12-29): 어려움부터 같은 쪽 셋까지 함께, 다음 묶음은 쉼 뒤에. 보통은 그대로.

const ENEMY := preload("res://scenes/enemy.tscn")

var _now := 0.0
var _root: Node2D
var _hero: Player


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()
	EnemyAttack.active_windups = 0
	_root = auto_free(Node2D.new())
	add_child(_root)
	_hero = Player.new()
	_root.add_child(_hero)
	_hero.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0
	CommanderMoves.reset()


func _ninja(at: Vector2, mode: int) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/myeong_skull_ninja.tres") as EnemyData
	e.target = _hero
	e.ai_seed = _root.get_child_count()
	e.difficulty_mode = mode
	e.position = at
	_root.add_child(e)
	e.set_physics_process(false)
	return e


func _shoot(e: Enemy) -> void:
	assert_bool(TellTurn.holds(e)).is_false()
	assert_bool(e.attack.begin_windup(e.global_position, _hero)).is_true()
	TellTurn.started(e)


func test_same_side_shoots_together_and_the_rest_waits() -> void:
	for mode in [1, 2]:
		CommanderMoves.reset()
		EnemyAttack.active_windups = 0
		_now += 10.0
		var a := _ninja(Vector2(200, 0), mode)
		var b := _ninja(Vector2(190, 60), mode)
		var c := _ninja(Vector2(190, -60), mode)
		var d := _ninja(Vector2(200, 20), mode)
		var far := _ninja(Vector2(-200, 0), mode)
		_shoot(a)
		assert_bool(TellTurn.holds(far)).override_failure_message("맞은쪽은 다음 묶음").is_true()
		_shoot(b)
		_shoot(c)
		assert_bool(TellTurn.holds(d)).override_failure_message("한 묶음은 셋까지").is_true()
		assert_str(VolleyBeat.key_for(a)).is_not_empty()
		assert_str(VolleyBeat.key_for(a)).is_equal(VolleyBeat.key_for(c))
		for e: Enemy in [a, b, c]:
			e.attack.cancel()
		_now += TellTurn.data().at(TellTurn.data().shot_gap, mode) + 0.01
		_shoot(far)
		assert_str(VolleyBeat.key_for(far)).override_failure_message("혼자 쏜 것은 상한 없음").is_empty()
		for e: Enemy in [a, b, c, d, far]:  # 다음 난이도 판에 예고가 남지 않게
			e.free()


func test_asking_writes_nothing() -> void:
	var a := _ninja(Vector2(200, 0), 1)
	for i in 5:
		assert_int(ShotTurns.ask(a, _hero, TellTurn.data(), _now)).is_equal(ShotTurns.Say.OPEN)
	assert_bool(a.has_meta(ShotTurns.META)).is_false()


func test_normal_is_untouched() -> void:
	var a := _ninja(Vector2(200, 0), 0)
	assert_bool(ShotTurns.takes(a, TellTurn.data())).is_false()
	_shoot(a)
	assert_bool(a.has_meta(ShotTurns.META)).is_false()


## 뿌리: 대형 자료도 일제 사격 표시도 없이 쏘는 졸병은 모두 이 차례를 받는다.
func test_every_lone_shooter_takes_turns() -> void:
	for id: String in ["myeong_skull_ninja", "tsushima_wako_c"]:
		var x := ENEMY.instantiate() as Enemy
		x.data = load("res://data/enemies/%s.tres" % id) as EnemyData
		x.target = _hero
		x.difficulty_mode = 1
		_root.add_child(x)
		x.set_physics_process(false)
		assert_bool(ShotTurns.takes(x, TellTurn.data())).override_failure_message(id).is_true()
