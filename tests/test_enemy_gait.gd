extends GdUnitTestSuite
## 적 달리기 몸무게 (EnemyGait, 12-13): 영웅과 같은 MoveBody 셈 — 출발은 가는 쪽으로 숙이고, 멈추면 젖히고, 걸으면 디딤 눌림.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func _spawn() -> Enemy:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 600)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(SOLDIER, Vector2.ZERO)
	e.set_physics_process(false)
	e.sprite.speed_scale = 1.0
	return e


func test_start_leans_forward_stop_leans_back() -> void:
	assert_object(EnemyMotionData.get_default().gait).is_not_null()
	var e := _spawn()
	e.velocity = Vector2(e.move_speed, 0.0)  # 오른쪽으로 출발
	EnemyGait.tick(e, 0.05, true)
	assert_float(float(EnemyGait.pose(e)[1])).is_greater(0.0)  # 가는 쪽(오른쪽)으로 숙임
	for i in 10:
		EnemyGait.tick(e, 0.05, true)
	e.velocity = Vector2.ZERO  # 멈춤 (적은 미끄러짐 없이 바로 0)
	EnemyGait.tick(e, 0.05, false)
	assert_float(float(EnemyGait.pose(e)[1])).is_less(0.0)  # 뒤로 젖힘
	for i in 20:
		EnemyGait.tick(e, 0.05, false)
	assert_float(float(EnemyGait.pose(e)[1])).is_equal(0.0)  # 다시 선다
	assert_vector(EnemyGait.pose(e)[0] as Vector2).is_equal(Vector2.ONE)
	e.free()


func test_steps_squash_while_running() -> void:
	var e := _spawn()
	e.velocity = Vector2(0.0, e.move_speed)
	var squashed := false
	for i in 30:
		EnemyGait.tick(e, 1.0 / 60.0, true)
		if (EnemyGait.pose(e)[0] as Vector2).y < 0.999:
			squashed = true
	assert_bool(squashed).is_true()
	assert_float(absf(float(EnemyGait.pose(e)[1]))).is_less(0.0001)  # 위아래로 가면 기울지 않는다
	e.free()


## 그림에 실제로 걸린다: 달리는 잡몹 그림 갱신(EnemySprite.update) 뒤 그림이 가는 쪽으로 기운다 (클라우드 검토 12-13).
func test_sprite_update_applies_gait_lean() -> void:
	var e := _spawn()
	var rest := e.sprite.rotation
	e.velocity = Vector2(e.move_speed, 0.0)
	EnemySprite.update(e, false)
	assert_str(String(e.sprite.animation)).starts_with("run")
	assert_float(float(EnemyGait.pose(e)[1])).is_greater(0.0)
	EnemySprite.pose(e, 0.0)
	assert_float(e.sprite.rotation).is_not_equal(rest)
	e.free()


## 잡몹은 두 걸음에 한 번 그림 갱신: 몸무게 시간은 건너뛴 걸음만큼 흐른다 (최대 MAX_CATCHUP).
func test_elapsed_counts_skipped_physics_steps() -> void:
	var e := _spawn()
	var dt := e.get_physics_process_delta_time()
	var now := Engine.get_physics_frames()
	e.set_meta(EnemyGait.FRAME, now - 2)
	assert_float(EnemyGait.elapsed(e)).is_equal_approx(dt * 2.0, 0.00001)
	e.set_meta(EnemyGait.FRAME, now - 50)
	assert_float(EnemyGait.elapsed(e)).is_equal_approx(dt * float(EnemyMotionData.get_default().gait_max_catchup), 0.00001)
	assert_float(EnemyGait.elapsed(e)).is_equal_approx(dt, 0.00001)  # 같은 걸음에 또 불러도 한 걸음 (0이 되지 않게)
	e.remove_meta(EnemyGait.FRAME)
	assert_float(EnemyGait.elapsed(e)).is_equal_approx(dt, 0.00001)  # 처음 부르면 한 걸음
	e.free()


## 달리기가 아니면(공격·맞음·선 자세) 숙임이 풀려 선 자세로 돌아온다.
func test_not_running_returns_to_rest() -> void:
	var e := _spawn()
	e.velocity = Vector2(e.move_speed, 0.0)
	for i in 6:
		EnemyGait.tick(e, 0.05, true)
	for i in 30:
		EnemyGait.tick(e, 0.05, false)  # 공격 중 (빠르기는 남아 있어도 running 아님)
	assert_float(float(EnemyGait.pose(e)[1])).is_equal(0.0)
	assert_vector(EnemyGait.pose(e)[0] as Vector2).is_equal(Vector2.ONE)
	e.free()


## 움직임 자료를 끄면 몸무게도 꺼진다 (pose는 그대로 [1, 0, 0]).
func test_disabled_motion_has_no_gait() -> void:
	var d := EnemyMotionData.get_default()
	var was := d.enabled
	d.enabled = false
	var e := _spawn()
	e.velocity = Vector2(e.move_speed, 0.0)
	EnemyGait.tick(e, 0.05, true)
	assert_object(EnemyGait.of(e)).is_null()
	assert_vector(EnemyGait.pose(e)[0] as Vector2).is_equal(Vector2.ONE)
	assert_float(float(EnemyGait.pose(e)[1])).is_equal(0.0)
	d.enabled = was
	e.free()
