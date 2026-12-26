extends GdUnitTestSuite
## 봇 22 후보: 화살 비키기가 봇 한 틱(BotDecision.tick)에 이어져 있나 (끊기면 말없이 봇 20이 된다) · 진짜 전장에서 화살이 사는 곳(EnemySpawner)을 보나 · 화면 밖은 안 보나.

const STAGE := "res://data/stages/hansan_1592.tres"

var _keep: Dictionary
var _on: bool
var _skilled: Array
var _sim: StageSim


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_on = BotArrow.ON
	_skilled = [SimSkilled.on, SimSkilled.prob, SimSkilled.delay]
	BotHands.P = BotProfile.of("human")
	BotHands.P["react"] = [0.0, 0.0]
	BotHands.P["miss"] = 0.0
	BotHands.P["crowd"] = 0.0
	BotHands.P["walk_err"] = 0.0
	BotHands.P["walk_p"] = 1.0
	BotHands.P["charge"] = false  # 끔 틱에 쥔 4번이 켬 틱을 막지 않게
	_sim = StageSim.new(self)
	await _sim.setup_stage(ResourceLoader.load(STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)


func after_test() -> void:
	_sim.free_all()
	SimSkilled.on = _skilled[0]  # BotHands.bind가 바꾼다
	SimSkilled.prob = _skilled[1]
	SimSkilled.delay = _skilled[2]
	SimSkilled.reset()
	BotHands.P = _keep
	BotArrow.ON = _on
	BotArrow.reset()
	BossSim.reset_globals()


func test_arrow_lives_under_the_spawner_not_beside_the_hero() -> void:
	_arrow(250.0)
	assert_object(_sim.player.get_parent()).is_not_same(_sim.spawner)
	BotArrow.reset()
	assert_int(BotArrow.look(_sim, [], 0, 1.0).size()).is_equal(1)


func test_off_screen_arrow_is_not_seen() -> void:
	_arrow(4000.0)
	BotArrow.reset()
	assert_int(FightSense.on_screen(_sim.spawner, _sim.player.global_position)).is_equal(1)
	assert_int(BotArrow.look(_sim, [], 0, 1.0).size()).is_equal(0)
	assert_int(int(BotArrow.c["seen"])).is_equal(0)


func test_one_tick_of_the_bot_steps_aside_only_when_on() -> void:
	_arrow(250.0)
	var foe := _sim.spawner.spawn_at(preload("res://data/enemies/waegun_soldier.tres"), _sim.player.global_position + Vector2(600.0, 0.0))
	assert_object(foe).is_not_null()
	for on: bool in [false, true]:
		BotArrow.ON = on
		_sim.player.set_move_input(Vector2.ZERO)
		BotHands._bound = 0  # 새 판처럼 (BotArrow.reset도 여기서)
		BotDecision.tick(_sim, [foe], "w1", [1.0], {"_tell": TellLog.new()})
		assert_int(int(BotArrow.c["threat"])).is_equal(1 if on else 0)
		if on:
			assert_int(int(BotArrow.c["walk"]) + int(BotArrow.c["dash"])).is_equal(1)
			assert_float(absf(_sim.player.move_input.y) + float(_sim.player.is_dashing())).is_greater(0.9)


func _arrow(dist: float) -> void:
	var a := EnemyArrow.new()
	a.speed = 800.0
	a.direction = Vector2.RIGHT
	_sim.spawner.add_child(a)
	a.global_position = _sim.player.global_position - Vector2(dist, 0.0)
	a.set_physics_process(false)
