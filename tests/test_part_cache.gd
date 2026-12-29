extends GdUnitTestSuite
## 벌어지는 쪽 간격 (CommanderFormation.part_every): 몸마다 간격 안엔 앞 값, 간격 뒤·몸 수 바뀜은 새로, 0이면 늘 새로.

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	CommanderFormation.part_every = 0.2
	player = auto_free(Player.new())
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = player
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	CommanderFormation.part_every = 0.2
	BossSim.reset_globals()


func _enemy() -> Enemy:
	var e := sp.spawn_one()
	e.set_physics_process(false)
	return e


func test_cached_inside_window_then_fresh_after() -> void:
	var e := _enemy()
	var key := CommanderFormation.PART_META
	e.set_meta(key, [FightSense.now(), EnemySteer.roster, Vector2(5, 5)])
	assert_vector(CommanderFormation.parting(e)).is_equal(Vector2(5, 5))  # 간격 안: 앞 값
	e.set_meta(key, [FightSense.now() - 1.0, EnemySteer.roster, Vector2(5, 5)])
	assert_vector(CommanderFormation.parting(e)).is_not_equal(Vector2(5, 5))  # 간격 지남: 새로 (홀로라 0)


func test_roster_change_and_zero_interval_are_fresh() -> void:
	var e := _enemy()
	var key := CommanderFormation.PART_META
	e.set_meta(key, [FightSense.now(), EnemySteer.roster - 1, Vector2(5, 5)])
	assert_vector(CommanderFormation.parting(e)).is_not_equal(Vector2(5, 5))  # 몸 수가 바뀜
	CommanderFormation.part_every = 0.0
	e.set_meta(key, [FightSense.now(), EnemySteer.roster, Vector2(5, 5)])
	assert_vector(CommanderFormation.parting(e)).is_not_equal(Vector2(5, 5))  # 끔


func test_stagger_differs_by_id() -> void:
	var seen := {}
	for i in 8:
		var e := _enemy()
		CommanderFormation.parting(e)
		var c: Array = e.get_meta(CommanderFormation.PART_META)
		seen[snappedf(float(c[0]), 0.001)] = true
	assert_int(seen.size()).is_greater(1)  # 몸마다 시각이 엇갈린다
