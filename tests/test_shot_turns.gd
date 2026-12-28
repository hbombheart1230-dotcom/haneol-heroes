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


## 세 방향에 하나씩, 또는 한쪽에 일곱: 아무도 영영 못 쏘지 않는다 (독립 검토 12-29).
func test_nobody_waits_forever() -> void:
	for mode in [1, 2]:
		for many: Array in [[Vector2(200, 0), Vector2(-100, 173), Vector2(-100, -173)], range(7).map(func(i: int) -> Vector2: return Vector2(200, i * 12 - 36))]:
			CommanderMoves.reset()
			EnemyAttack.active_windups = 0
			_now += 10.0
			var all: Array[Enemy] = []
			var shots := {}
			var ready_at := {}
			for at: Vector2 in many:
				all.append(_ninja(at, mode))
			var t := 0.0
			while t < 12.0:
				for i in all.size():
					var e := all[i]
					if e.attack.state == EnemyAttack.State.WINDUP and _now >= float(ready_at[i]) - 1.8:
						e.attack.cancel()
					if e.attack.state == EnemyAttack.State.READY and _now >= float(ready_at.get(i, 0.0)) and not TellTurn.holds(e):
						e.attack._cooldown = 0.0
						if e.attack.begin_windup(e.global_position, _hero):
							TellTurn.started(e)
							shots[i] = int(shots.get(i, 0)) + 1
							ready_at[i] = _now + 2.4
				_now += 0.05
				t += 0.05
			assert_int(shots.size()).override_failure_message("난이도 %d, %d마리: %s" % [mode, many.size(), shots]).is_equal(many.size())
			for e in all:
				e.free()


## 차례 밖에서 시작한 쏘기는 묶음의 열쇠도 쉼도 건드리지 않는다.
func test_a_forced_shot_does_not_touch_the_group() -> void:
	var a := _ninja(Vector2(200, 0), 1)
	var b := _ninja(Vector2(190, 60), 1)
	var far := _ninja(Vector2(-200, 0), 1)
	_shoot(a)
	_shoot(b)
	_now += 0.3
	var at := ShotTurns._at
	assert_bool(far.attack.begin_windup(far.global_position, _hero)).is_true()
	TellTurn.started(far)
	assert_float(ShotTurns._at).is_equal(at)
	assert_str(VolleyBeat.key_for(a)).is_not_empty()
	assert_str(ShotTurns.deflect_key(VolleyBeat.key_for(a))).is_empty()


## 긴 내닫기 끝을 노린 쏘기: 묶음 사이 쉼에 안 막히고, 쉼을 다시 재지도 않는다. 그 표시만으로 여느 쏘기까지 풀리지는 않는다.
func test_a_dash_end_shot_is_outside_the_turn() -> void:
	var a := _ninja(Vector2(200, 0), 1)
	var far := _ninja(Vector2(-200, 0), 1)
	_shoot(a)
	_now += 0.5
	a.attack.cancel()
	far.set_meta(&"long_dash_seen", _now)
	assert_bool(TellTurn.holds(far)).is_true()
	var at := ShotTurns._at
	ShotTurns.free = far
	assert_bool(TellTurn.holds(far)).is_false()
	assert_bool(far.attack.begin_windup(far.global_position, _hero)).is_true()
	TellTurn.started(far)
	ShotTurns.free = null
	assert_float(ShotTurns._at).is_equal(at)


## 기다리다 쓰러진 적이 쌓이지 않는다.
func test_old_waits_are_dropped() -> void:
	var a := _ninja(Vector2(200, 0), 1)
	for i in 40:
		ShotTurns._waits[-1 - i] = [_now, _now]
	_now += 5.0
	ShotTurns.wait(a, _now)
	assert_int(ShotTurns._waits.size()).is_equal(1)
