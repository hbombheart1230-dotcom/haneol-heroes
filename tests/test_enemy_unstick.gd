extends GdUnitTestSuite
## 갇힘 풀기 (EnemyUnstick): 영웅이 못 닿는 주머니·구석에 낀 적은 영웅 둘레에 다시 솟는다 (초충도 들쥐, 12-04).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MOUSE := "res://data/enemies/cc_mouse.tres"
const BOSS := "res://data/enemies/waegun_commander.tres"
const MID_BOSS := "res://data/enemies/cc_hopper_captain.tres"

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _enemy(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	return e


## 가려는데 제자리 3초 → 영웅 둘레(등장 거리 안)로 옮겨 솟는다.
func test_wedged_enemy_rises_near_hero() -> void:
	var e := _enemy(MOUSE, Vector2(860, -400))
	var want := Vector2(-e.move_speed, 0)
	var ai := Enemy.ai_data()
	var steps := int(ceil(ai.unstick_secs / 0.1)) + 1
	for i in steps:
		e.unstick.tick(e, 0.1, want)
	assert_int(e.unstick.moved).is_equal(0)  # 장애물에 안 닿음 = 무리에 막힘: 그대로
	var rng_before := sp.rng.state
	for i in steps:
		e._detour_left = 0.4  # 막는 원에 부딪힘 (EnemySteer.note_obstacle)
		e.unstick.tick(e, 0.1, want)
	assert_int(e.unstick.moved).is_equal(1)
	assert_int(sp.rng.state).is_equal(rng_before)  # 생성기 난수 차례를 쓰지 않는다 (뒤 등장 자리가 그대로)
	assert_float(e.global_position.length()).is_less_equal(420.0 * 1.5 + 1.0)
	assert_bool(SpawnEntry.rising(e)).is_true()


## 화면이 있으면 옮긴 자리는 늘 화면 밖 (보는 앞에서 툭 옮겨지지 않게, 12-27).
func test_moved_enemy_never_lands_on_the_screen() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.zoom = Vector2(2, 2)
	cam.make_current()
	cam.force_update_scroll()
	var half := sp.view_half()
	assert_float(half.x).is_less(INF)
	for i in 12:
		var e := _enemy(MOUSE, Vector2(900, -400))
		e.unstick.relocate(e, player.global_position, 0.4)
		var off := e.global_position - CameraView.center(cam)
		assert_bool(absf(off.x) > half.x or absf(off.y) > half.y).override_failure_message("%s 화면 반 %s" % [off, half]).is_true()


## 움직이고 있거나, 가려 하지 않거나(서서 쏘기·대형 대기), 영웅 곁이면 그대로.
func test_moving_idle_or_close_enemy_stays() -> void:
	var ai := Enemy.ai_data()
	var steps := int(ceil(ai.unstick_secs / 0.1)) + 5
	var walker := _enemy(MOUSE, Vector2(860, -400))
	for i in steps:
		walker.global_position += Vector2(-30, 0)  # 0.1초에 30px씩 다가감
		walker.unstick.tick(walker, 0.1, Vector2(-walker.move_speed, 0))
	assert_int(walker.unstick.moved).is_equal(0)
	var idle := _enemy(MOUSE, Vector2(860, 400))
	for i in steps:
		idle.unstick.tick(idle, 0.1, Vector2.ZERO)
	assert_int(idle.unstick.moved).is_equal(0)
	var close := _enemy(MOUSE, Vector2(100, 0))
	for i in steps:
		close.unstick.tick(close, 0.1, Vector2(-close.move_speed, 0))
	assert_int(close.unstick.moved).is_equal(0)


func test_boss_is_left_to_chase_dash() -> void:
	var b := _enemy(BOSS, Vector2(860, -400))
	var steps := int(ceil(Enemy.ai_data().unstick_secs / 0.1)) + 5
	for i in steps:
		b.unstick.tick(b, 0.1, Vector2(-b.move_speed, 0))
	assert_int(b.unstick.moved).is_equal(0)


func _stuck_ticks(e: Enemy, want: Vector2) -> void:
	for i in int(ceil(Enemy.ai_data().unstick_secs / 0.1)) + 5:
		e._detour_left = 0.4
		e.unstick.tick(e, 0.1, want)


## 검토 12-04: 중간 우두머리, 물러나는 적(영웅 반대쪽으로 가려 함), 공격 중(예고)인 적은 옮기지 않는다.
func test_mid_boss_retreat_and_attack_are_left_alone() -> void:
	var mid := _enemy(MID_BOSS, Vector2(860, -400))
	_stuck_ticks(mid, Vector2(-mid.move_speed, 0))
	assert_int(mid.unstick.moved).is_equal(0)
	var back := _enemy(MOUSE, Vector2(240, 0))
	_stuck_ticks(back, Vector2(back.move_speed, 0))  # 영웅(0,0) 반대쪽
	assert_int(back.unstick.moved).is_equal(0)
	var busy := _enemy(MOUSE, Vector2(860, 400))
	busy.attack.state = EnemyAttack.State.WINDUP
	_stuck_ticks(busy, Vector2(-busy.move_speed, 0))
	assert_int(busy.unstick.moved).is_equal(0)


## 진짜 물리로: 막는 원 둘이 벽이 되고 걷는 곳(walk_area)이 위아래를 막은 주머니에 든 들쥐 — 영웅 쪽으로 밀다가
## 장애물 따라 돌기(옆걸음)로 바뀌어도 '다가가려 함'으로 세어 솟는다 (검토 12-04: 돌린 뒤 속도로 재면 영영 안 셈).
func test_pocketed_mouse_in_real_physics_rises() -> void:
	var ob: Obstacles = auto_free(Obstacles.new())
	add_child(ob)
	ob.build(PackedVector3Array([Vector3(500, -120, 150), Vector3(500, 120, 150)]))
	sp.walk_area = PackedVector2Array([Vector2(-900, -250), Vector2(900, -250), Vector2(900, 250), Vector2(-900, 250)])
	var e := sp.spawn_at(load(MOUSE) as EnemyData, Vector2(760, 0))
	e.target = player
	for i in 360:
		await get_tree().physics_frame
		if e.unstick.moved > 0:
			break
	assert_int(e.unstick.moved).is_greater_equal(1)
