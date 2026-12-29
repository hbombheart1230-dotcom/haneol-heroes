extends GdUnitTestSuite
## 늦은 틀 '생각 한 번' (EnemyThink): 같은 그리기 틀의 둘째 걸음부터 앞 방향 결과를 쓰고, 틀당 1걸음·손 걸음에서는 늘 새로 셈.

const DT := 1.0 / 60.0

var player: Player


func before_test() -> void:
	BossSim.reset_globals()
	EnemyThink.on = true
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(2500, 0)


func after_test() -> void:
	EnemyThink.on = true
	BossSim.reset_globals()


var sp: EnemySpawner


func _enemy() -> Enemy:
	if sp == null:
		sp = auto_free(EnemySpawner.new())
		sp.enemy_scene = preload("res://scenes/enemy.tscn")
		sp.target = player
		sp.horde_enabled = false
		add_child(sp)
		sp.set_physics_process(false)
	var e := sp.spawn_one()
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	for i in 90:  # 솟아오르는 동안
		e._physics_process(DT)
	e.global_position = Vector2.ZERO
	return e


func test_second_step_of_one_draw_frame_reuses() -> void:
	var e := _enemy()
	e.think_ok = true
	e.think_pf = Engine.get_process_frames()
	e.think_ph = Engine.get_physics_frames() - 1  # 같은 그리기 틀, 앞 물리 틀
	assert_bool(EnemyThink.fresh(e, false)).is_false()


func test_busy_or_new_frame_or_manual_step_is_fresh() -> void:
	var e := _enemy()
	e.think_ok = true
	e.think_pf = Engine.get_process_frames()
	e.think_ph = Engine.get_physics_frames() - 1
	assert_bool(EnemyThink.fresh(e, true)).is_true()  # 공격 중
	e.think_ok = true
	e.think_pf = Engine.get_process_frames() - 1
	assert_bool(EnemyThink.fresh(e, false)).is_true()  # 다른 그리기 틀
	e.think_ok = true
	e.think_pf = Engine.get_process_frames()
	e.think_ph = Engine.get_physics_frames()
	assert_bool(EnemyThink.fresh(e, false)).is_true()  # 같은 물리 틀(손 걸음·시뮬)


func test_manual_steps_are_always_fresh() -> void:
	var e := _enemy()
	for i in 6:  # 같은 물리 틀 번호로 손 걸음(시험·시뮬): 한 번도 건너뛰지 않는다
		assert_bool(EnemyThink.fresh(e, false)).is_true()


func test_reused_step_uses_the_previous_result() -> void:
	var e := _enemy()
	e.think_ok = true
	e.think_pf = Engine.get_process_frames()
	e.think_ph = Engine.get_physics_frames() - 1  # 같은 그리기 틀의 뒤 걸음
	e.think_vel = Vector2(77, 0)
	e.think_adj = Vector2(77, 0)
	e._physics_process(DT)
	assert_float(e.think_adj.x).is_equal(77.0)  # 앞 걸음의 결과를 그대로 (새로 안 셈)
	assert_float(e.think_vel.x).is_equal(77.0)
	e.think_ok = true
	e.think_pf = Engine.get_process_frames() - 1  # 다음 그리기 틀: 새로 셈
	e.think_adj = Vector2(77, 0)
	e._physics_process(DT)
	assert_float(e.think_adj.x).is_not_equal(77.0)  # 새로 셈
	assert_float(e.think_vel.x).is_not_equal(77.0)
