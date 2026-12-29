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
	if sp != null:
		sp.free()
		sp = null
	EnemyThink.on = true
	BossSim.reset_globals()


var sp: EnemySpawner


func _enemy() -> Enemy:
	if sp == null:
		sp = EnemySpawner.new()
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


## 한 그리기 틀에 2·3걸음을 억지로 돌린다 (앞 결과를 쓰는 길): 공격(예고) 중 걸음은 한 번도 건너뛰지 않고(늘 새로 셈, 시계·판정은 걸음마다),
## 공격이 실제로 일어나며, 한가한 걸음은 실제로 앞 결과를 쓴다. (공격 시작 걸음 수 자체는 엔진 시계가 섞여 판마다 흔들려 같다고 못 박지 않는다.)
func test_forced_reuse_never_skips_a_busy_step() -> void:
	seed(7)
	var e := _enemy()
	player.global_position = Vector2(60, 0)
	var busy_steps := 0
	var reused := 0
	var skipped_busy := 0
	for i in 600:
		var was_busy: bool = e.attack != null and e.attack.is_busy()
		if i % 3 != 0:  # 3걸음 가운데 2·3번째: 같은 그리기 틀·다른 물리 틀
			e.think_pf = Engine.get_process_frames()
			e.think_ph = Engine.get_physics_frames() - 1
			e.think_ok = not was_busy  # 실제로는 앞 걸음이 공격 중이었으면 think_ok가 거짓
		var before := e.think_adj
		e._physics_process(DT)
		var now_busy: bool = e.attack != null and e.attack.is_busy()
		if was_busy:
			busy_steps += 1
			if e.think_ok and now_busy:  # 공격 중 걸음에서 fresh()가 '한가함'으로 적었다 = 건너뛴 것
				skipped_busy += 1
		elif i % 3 != 0 and not now_busy and e.think_ok and before == e.think_adj:
			reused += 1
	assert_int(busy_steps).is_greater(10)
	assert_int(skipped_busy).is_equal(0)
	assert_int(reused).is_greater(10)


func test_windup_reserve_not_double_booked_when_reused() -> void:
	WindupReserve.clear()
	var s := Object.new()
	assert_bool(EnemyThink.stage_fresh(s)).is_true()
	WindupReserve.note(s, 2)
	s.set_meta(&"think_at", [Engine.get_process_frames(), Engine.get_physics_frames() - 1])
	assert_bool(EnemyThink.stage_fresh(s)).is_false()  # 같은 틀의 뒤 걸음: 앞 값 그대로
	assert_int(WindupReserve.slots()).is_equal(2)  # 자리가 겹쳐 늘지 않음
	s.free()
