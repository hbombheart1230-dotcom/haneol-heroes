extends GdUnitTestSuite
## 대장전 옆 적장의 붙기 표 (12-29, CommanderEngage side_*): 대장이 표를 쥐어도 옆 적장 하나는 붙는다. 뛰어서 닿을 거리에서만 받고,
## 대장이 큰 예고 중이면 안 받고 쥔 것도 놓는다. 둘째 옆 적장은 기다린다. 대장이 없으면 예전 그대로.

var sp: EnemySpawner
var player: Player
var boss: Enemy
var a: Enemy
var b: Enemy
var now := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	CommanderMoves.reset()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 1
	add_child(sp)
	sp.set_physics_process(false)
	boss = _calm(sp.spawn_at(BossModePick.apply((load("res://data/stages/manchuria_395.tres") as StageTheme).boss), Vector2(0, -150)))
	a = _put("waegun_captain", Vector2(300, 0))
	b = _put("waegun_captain", Vector2(-300, 0))


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()
	CommanderMoves.reset()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _put(id: String, at: Vector2) -> Enemy:
	return _calm(sp.spawn_at(load("res://data/enemies/%s.tres" % id), at))


func _calm(e: Enemy) -> Enemy:
	e.set_physics_process(false)
	e.target = player
	e.attack.cancel()
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	return e


func _steer(e: Enemy) -> Vector2:
	var chase := (player.global_position - e.global_position).normalized() * CommanderMovesActs.own_speed(e)
	return CommanderEngage.steer(e, player, CommanderMoves.data(), chase, now)


func test_a_captain_runs_in_while_the_commander_holds_the_ticket() -> void:
	_steer(boss)
	var v := _steer(a)
	assert_bool(CommanderEngage.holds(a)).is_true()
	assert_float(v.length()).is_equal_approx(CommanderMovesActs.own_speed(a) * CommanderMoves.data().side_run, 1.0)
	assert_float(v.normalized().dot(Vector2.LEFT)).is_greater(0.99)
	_steer(b)
	assert_bool(CommanderEngage.holds(b)).override_failure_message("옆 적장은 한 번에 하나만 붙는다").is_false()
	a.attack.windup_serial += 1  # 쳤다
	_steer(a)
	assert_bool(CommanderEngage.holds(a)).is_false()
	_steer(b)
	assert_bool(CommanderEngage.holds(b)).override_failure_message("다음은 둘째").is_true()


## 진짜 대장전처럼 대형 자리가 있을 때도 배수가 두 번 곱해지지 않는다 (독립 검토 2d253078: 1.55 × 1.5 = 2.3배).
func test_the_run_is_not_multiplied_twice_in_formation() -> void:
	CommanderFormation.refresh(get_tree(), player)
	assert_bool(BossRanks.on(CommanderFormation.members)).is_true()
	assert_bool(CommanderFormation.has_slot(a, player)).is_true()
	var own := CommanderMovesActs.own_speed(a)
	for x: float in [350.0, 500.0, 700.0, 1500.0]:
		a.global_position = Vector2(x, 0)
		CommanderEngage.reset()
		var v := _steer(a)
		assert_float(v.length()).override_failure_message("%d px: %.0f" % [x, v.length()]).is_less_equal(own * CommanderEngage.run_mult(a, CommanderMoves.data()) + 1.0)


func test_no_ticket_from_too_far() -> void:
	a.global_position = Vector2(1500, 0)
	var v := _steer(a)
	assert_bool(CommanderEngage.holds(a)).is_false()
	assert_float(v.length()).override_failure_message("표 없이 먼저 뛰어온다").is_equal_approx(CommanderMovesActs.own_speed(a) * CommanderMoves.data().side_run, 1.0)


func test_the_commanders_big_tell_keeps_captains_out() -> void:
	_steer(a)
	assert_bool(CommanderEngage.holds(a)).is_true()
	var big: EnemyAttackData = null
	for d: EnemyAttackData in boss.attack.patterns:
		if BigHit.is_big(d):
			big = d
	assert_object(big).is_not_null()
	boss.attack.data = big
	boss.attack.state = EnemyAttack.State.WINDUP
	assert_bool(BossHush.big_tell(boss)).is_true()
	_steer(a)
	assert_bool(CommanderEngage.holds(a)).is_false()
	_steer(b)
	assert_bool(CommanderEngage.holds(b)).is_false()
	boss.attack.state = EnemyAttack.State.READY
	boss.attack.data = EnemyAttackData.new()  # 큰 예고가 끝났다
	now += 5.0
	_steer(a)
	assert_bool(CommanderEngage.holds(a)).override_failure_message("쉼 없이 다시").is_true()


func test_the_hunt_keeps_the_old_ticket() -> void:
	FoeHunt._active = true
	assert_object(CommanderEngage.lord_of(a, CommanderMoves.data())).is_null()
	FoeHunt.stop()
	assert_object(CommanderEngage.lord_of(a, CommanderMoves.data())).is_same(boss)


func test_normal_keeps_the_old_ticket() -> void:
	a.difficulty_mode = 0
	assert_object(CommanderEngage.lord_of(a, CommanderMoves.data())).override_failure_message("보통은 어려움부터의 표를 안 쓴다").is_null()


func test_without_a_commander_nothing_changes() -> void:
	boss.health.current = 0
	assert_object(CommanderEngage.lord_of(a, CommanderMoves.data())).is_null()
	_steer(a)
	assert_int(CommanderEngage.holder()).is_equal(a.get_instance_id())
