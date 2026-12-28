extends GdUnitTestSuite
## 적장 붙기 차례 (12-21 '붙어서 안 침'): CommanderEngage 둘레 걸음·표 하나·치면 놓고 빠짐·대장 먼저.

var _now := 0.0


func before_test() -> void:
	_now = 10.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderMoves.override = null
	CommanderMoves.reset()


func _data() -> CommanderMovesData:
	var d := (load(CommanderMoves.PATH) as CommanderMovesData).duplicate(true) as CommanderMovesData
	CommanderMoves.override = d
	return d


func _enemy(boss: bool = false) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = not boss
	e.data.is_boss = boss
	e.data.move_speed = 100.0
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.windup = 0.8
	a.cooldown = 2.0
	e.data.attack = a
	e.attack = EnemyAttack.new(a)
	e.ai_seed = 11
	return e


func _hero() -> Player:
	var p: Player = auto_free(Player.new())
	p.global_position = Vector2.ZERO
	return p


func test_ring_dir() -> void:
	var inside := CommanderEngage.ring_dir(Vector2(100, 0), Vector2.ZERO, 200.0, 20.0, 1.0, 0.5)
	assert_vector(inside).is_equal(Vector2.RIGHT)  # 칼 안 → 바깥으로
	var far := CommanderEngage.ring_dir(Vector2(400, 0), Vector2.ZERO, 200.0, 20.0, 1.0, 0.5)
	assert_vector(far).is_equal(Vector2.LEFT)  # 멀면 다가감
	var on := CommanderEngage.ring_dir(Vector2(205, 0), Vector2.ZERO, 200.0, 20.0, 1.0, 0.5)
	assert_float(on.length()).is_equal_approx(0.5, 0.001)  # 둘레 위 → 옆으로 천천히
	assert_float(absf(on.dot(Vector2.RIGHT))).is_less(0.001)


## 쿨 중이면 둘레로 (붙지 않음), 쿨이 곧 끝나면 표를 받고 그대로 들어감.
func test_cooldown_rings_ready_engages() -> void:
	var d := _data()
	var p := _hero()
	var e := _enemy()
	e.global_position = Vector2(60, 0)
	e.attack._cooldown = 1.5
	var chase := Vector2(-100, 0)
	var v := CommanderEngage.steer(e, p, d, chase, _now)
	assert_float(v.x).is_greater(0.0)  # 영웅 칼 안 → 물러남
	assert_int(CommanderEngage.holder()).is_equal(0)
	e.attack._cooldown = 0.2
	assert_vector(CommanderEngage.steer(e, p, d, chase, _now)).is_equal(chase)
	assert_int(CommanderEngage.holder()).is_equal(e.get_instance_id())


## 표는 하나: 둘째는 둘레, 쥔 적이 예고를 시작하면(번호 바뀜) 놓고 engage_rest 동안 못 받음 → 둘째 차례.
func test_one_token_release_after_strike() -> void:
	var d := _data()
	var p := _hero()
	var a := _enemy()
	var b := _enemy()
	a.global_position = Vector2(400, 0)
	b.global_position = Vector2(0, 400)
	var chase := Vector2(-100, 0)
	assert_vector(CommanderEngage.steer(a, p, d, chase, _now)).is_equal(chase)
	assert_vector(CommanderEngage.steer(b, p, d, chase, _now)).is_not_equal(chase)
	a.attack.windup_serial += 1  # 쳤다
	a.attack._cooldown = 0.0
	CommanderEngage.steer(a, p, d, chase, _now)
	assert_int(CommanderEngage.holder()).is_equal(0)
	assert_vector(CommanderEngage.steer(b, p, d, chase, _now)).is_equal(chase)
	assert_int(CommanderEngage.holder()).is_equal(b.get_instance_id())
	assert_int(int(CommanderEngage.counts.get("strike", 0))).is_equal(1)


## 못 닿으면 engage_max 뒤 놓음. 대장은 정예에게서 표를 뺏는다.
func test_timeout_and_boss_first() -> void:
	var d := _data()
	var p := _hero()
	var a := _enemy()
	var boss := _enemy(true)
	a.global_position = Vector2(400, 0)
	boss.global_position = Vector2(0, 400)
	var chase := Vector2(-100, 0)
	CommanderEngage.steer(a, p, d, chase, _now)
	assert_vector(CommanderEngage.steer(boss, p, d, chase, _now)).is_equal(chase)
	assert_int(CommanderEngage.holder()).is_equal(boss.get_instance_id())
	CommanderEngage.reset()
	CommanderEngage.steer(a, p, d, chase, _now)
	CommanderEngage.steer(a, p, d, chase, _now + d.engage_max + 0.1)
	assert_int(int(CommanderEngage.counts.get("timeout", 0))).is_equal(1)


## 쏘는 적장은 맡지 않음 (걸음 그대로).
func test_shooter_untouched() -> void:
	var d := _data()
	var e := _enemy()
	e.attack.data.kind = EnemyAttackData.Kind.SHOOT
	assert_vector(CommanderEngage.steer(e, _hero(), d, Vector2(1, 2), _now)).is_equal(Vector2(1, 2))


## 영웅이 먼저 붙으면 (쉬는 중) 바깥으로 한 걸음 물러남, back_cooldown 안엔 다시 안 함 (둘레 걸음).
func test_back_step() -> void:
	var d := _data()
	var p := _hero()
	var e := _enemy()
	e.global_position = Vector2(60, 0)  # 칼 안 (칼 없는 영웅: ring_default)
	e.attack._cooldown = 2.0
	var v := CommanderEngage.steer(e, p, d, Vector2(-100, 0), _now)
	assert_float(v.x).is_greater(0.0)
	assert_float(v.length()).is_equal_approx(d.back_px / d.step_time, 0.01)
	assert_bool(e.has_meta(CommanderMovesActs.STEP)).is_true()
	assert_float(e.attack._cooldown).is_equal(2.0)  # 쿨은 그대로 (평타·재촉 없음)
	CommanderEngage.steer(e, p, d, Vector2(-100, 0), _now + 0.5)
	assert_int(int(CommanderEngage.counts.get("back", 0))).is_equal(1)


## 맞아 멈춘 동안: 적장이면 쉬는 시계가 흐르고, 끄거나 졸병이면 그대로.
func test_frozen_clock() -> void:
	var d := _data()
	var e := _enemy()
	e.attack._cooldown = 1.0
	CommanderEngage.tick_frozen(e, 0.25)
	assert_float(e.attack._cooldown).is_equal_approx(0.75, 0.001)
	d.freeze_clock = false
	CommanderEngage.tick_frozen(e, 0.25)
	assert_float(e.attack._cooldown).is_equal_approx(0.75, 0.001)
	d.freeze_clock = true
	var g := _enemy()
	g.data.is_elite = false  # 졸병은 그대로
	g.attack._cooldown = 1.0
	CommanderEngage.tick_frozen(g, 0.25)
	assert_float(g.attack._cooldown).is_equal_approx(1.0, 0.001)


## 걸음 빠르기는 몸에 걸린 값 (대장 빠르기·쫓기 빠르기·등장 배율) — 자료 값 아님 (12-21 '속도 안 먹힘').
func test_ring_uses_own_speed() -> void:
	var d := _data()
	var e := _enemy()
	e.global_position = Vector2(500, 0)
	e.attack._cooldown = 2.0
	e.move_speed = 230.0  # 자료 100
	var v := CommanderEngage.steer(e, _hero(), d, Vector2.ZERO, _now)
	assert_float(v.length()).is_equal_approx(230.0, 0.01)
	assert_float(CommanderMovesActs.own_speed(e)).is_equal_approx(230.0, 0.01)


## 못 걷는 적장 (고정 거대형, move_speed 0): 둘레·물러남 걸음을 하지 않음.
func test_immobile_untouched() -> void:
	var d := _data()
	var e := _enemy(true)
	e.move_speed = 0.0
	e.global_position = Vector2(60, 0)
	e.attack._cooldown = 2.0
	assert_vector(CommanderEngage.steer(e, _hero(), d, Vector2.ZERO, _now)).is_equal(Vector2.ZERO)
	assert_bool(e.has_meta(CommanderMovesActs.STEP)).is_false()



func test_near_enough_counts_the_run() -> void:
	var d := _data()
	var p := _hero()
	var e := _enemy()
	e.move_speed = 100.0
	e.attack.data.trigger_range = 160.0
	var far := 160.0 * 0.9 + 100.0 * d.side_run * d.engage_max * d.side_reach
	e.global_position = Vector2(far - 5.0, 0)
	assert_bool(CommanderEngage.near_enough(e, p, d)).is_true()
	e.global_position = Vector2(far + 5.0, 0)
	assert_bool(CommanderEngage.near_enough(e, p, d)).is_false()
