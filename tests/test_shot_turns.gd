extends GdUnitTestSuite
## 대형 밖에서 쏘는 졸병의 차례 (ShotTurns, 12-29): 어려움부터 같은 쪽 셋까지 함께, 다음 묶음은 쉼 뒤에. 보통도 받되 둘까지 (37).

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


## 보통 (37, 경복궁 대장전 화살): 둘까지 함께, 셋째와 맞은쪽은 쉼 뒤에. 켜는 난이도를 올리면 예전처럼 저마다 쏜다.
func test_normal_shoots_two_at_most() -> void:
	var a := _ninja(Vector2(200, 0), 0)
	var b := _ninja(Vector2(190, 60), 0)
	var c := _ninja(Vector2(190, -60), 0)
	var far := _ninja(Vector2(-200, 0), 0)
	_shoot(a)
	_shoot(b)
	assert_bool(TellTurn.holds(c)).is_true()
	a.attack.cancel()
	b.attack.cancel()
	_now += TellTurn.data().shot_gap[0] - 0.05
	assert_bool(TellTurn.holds(far)).override_failure_message("쉼이 끝나기 앞").is_true()
	_now += 0.06
	_shoot(far)
	var off := TellTurn.data().duplicate() as TellTurnData
	off.shot_from = 1
	assert_bool(ShotTurns.takes(a, off)).is_false()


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
	for mode in [0, 1, 2]:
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


## 저 혼자 치는 근접 졸병: left초 뒤에 친다.
func _melee(left: float) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/chaser.tres") as EnemyData
	e.target = _hero
	e.difficulty_mode = 1
	e.position = Vector2(-300, 0)
	_root.add_child(e)
	e.set_physics_process(false)
	assert_bool(e.attack.begin_windup(e.global_position, _hero)).is_true()
	TellTurn.lone(e)
	e.attack.late_hold = 0.0
	e.attack._timer = left
	return e


## 묶음에 드는 쏘기도 묶음 밖의 공격과는 치는 순간을 띄운다: 첫 사격과 0.31초 벌어진 공격에, 0.14초 뒤 든 둘째 사격이 0.17초까지 붙던 것 (12-29).
func test_joining_keeps_the_gap_to_other_attacks() -> void:
	var d := TellTurn.data()
	assert_float(d.at(d.grunt_beat, 1)).is_equal_approx(0.3, 0.001)
	for k: Array in [[0.31, true], [0.6, false]]:
		CommanderMoves.reset()
		EnemyAttack.active_windups = 0
		_now += 10.0
		var a := _ninja(Vector2(200, 0), 1)
		var b := _ninja(Vector2(190, 60), 1)
		var other := _melee(CommanderSpacing.strike_in_new(a.attack) + float(k[0]))
		_shoot(a)
		_now += 0.14
		a.attack._timer -= 0.14
		other.attack._timer -= 0.14
		assert_int(ShotTurns.ask(b, _hero, d, _now)).is_equal(ShotTurns.Say.JOIN)
		assert_bool(TellTurn.holds(b)).override_failure_message("첫 사격과 %.2f초" % k[0]).is_equal(k[1])
		for e: Enemy in [a, b, other]:
			e.free()


## 묶음에 드는 쏘기도 묶음 밖의 예고 수 상한을 지킨다 (묶음은 하나로 친다).
func test_joining_keeps_the_cap() -> void:
	var d := TellTurn.data()
	var a := _ninja(Vector2(200, 0), 1)
	var b := _ninja(Vector2(190, 60), 1)
	_shoot(a)
	var hit := CommanderSpacing.strike_in_new(a.attack)
	var others: Array[Enemy] = []
	for i in d.cap(false, 1):
		assert_bool(TellTurn.holds(b)).override_failure_message("%d개" % i).is_false()
		others.append(_melee(hit + 0.5 * (i + 1)))
	assert_bool(TellTurn.holds(b)).is_true()


## 기다리다 쓰러진 적이 쌓이지 않는다.
func test_old_waits_are_dropped() -> void:
	var a := _ninja(Vector2(200, 0), 1)
	for i in 40:
		ShotTurns._waits[-1 - i] = [_now, _now]
	_now += 5.0
	ShotTurns.wait(a, _now)
	assert_int(ShotTurns._waits.size()).is_equal(1)
