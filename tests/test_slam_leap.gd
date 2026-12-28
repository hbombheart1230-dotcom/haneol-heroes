extends GdUnitTestSuite
## 내려치기 뛰어들기 (사용자 2026-12-03 안 '가', EnemyAIData.slam_leap): 땅 내려치기 졸병은 예고 끝 slam_leap_time초 동안 겨눈 원
## 가장자리로 뛰어들어 맞는 순간 몸이 원 가장자리에 온다. 숫자(피해·반지름·예고)는 그대로, 영웅을 밀지 않음.
## 진짜 게임 확인은 tools/shots/slam_leap_gif.gd (들쥐 친 순간 영웅까지 187 → 104px, 2026-12-03).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MOUSE := "res://data/enemies/cc_mouse.tres"
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


## 들쥐를 겨눔 중으로 세운다: 원 중심 = 영웅 자리, 남은 예고 = left초.
func _winding(at: Vector2, left: float) -> Enemy:
	var e := sp.spawn_at(load(MOUSE) as EnemyData, at)
	e.set_physics_process(false)
	e.global_position = at
	var a := e.attack
	a.slam_leap = true
	a.state = EnemyAttack.State.WINDUP
	a.target_point = player.global_position
	a._timer = left
	a._windup_total = a.data.windup
	return e


## 남은 예고 동안 손으로 걸린다 (속도 × DT). 반환: 친 순간 자리.
func _leap(e: Enemy) -> Vector2:
	var p := e.global_position
	var a := e.attack
	while a._timer > 0.0:
		e.global_position = p
		p += EnemySteer.slam_leap(e, a) * DT
		a._timer -= DT
	return p


## 170px 밖에서 뛰기 시작해도 맞는 순간 몸이 원 가장자리 (반지름 + gap)에 온다.
func test_lands_at_circle_edge() -> void:
	player.global_position = Vector2.ZERO
	var e := _winding(Vector2(0, -170), Enemy.AI.slam_leap_time)
	var end := _leap(e)
	var want := e.attack.data.radius + Enemy.AI.slam_leap_gap
	assert_float(end.distance_to(Vector2.ZERO)).is_equal_approx(want, 4.0)
	e.free()


## 이미 원 가장자리 안이면 서 있음 (더 들어가지 않음).
func test_stays_when_already_close() -> void:
	player.global_position = Vector2.ZERO
	var e := _winding(Vector2(0, -70), 0.2)
	assert_vector(EnemySteer.slam_leap(e, e.attack)).is_equal(Vector2.ZERO)
	e.free()


## 영웅이 원 가장자리 쪽으로 걸어 나와 있어도 영웅 지금 자리에서 slam_leap_keep 안으로는 안 들어간다 (밀지 않음).
func test_does_not_crowd_hero() -> void:
	player.global_position = Vector2.ZERO
	var e := _winding(Vector2(0, -170), Enemy.AI.slam_leap_time)
	player.global_position = Vector2(0, -110)  # 원 중심(옛 자리)은 그대로
	var end := _leap(e)
	assert_float(end.distance_to(player.global_position)).is_greater_equal(Enemy.AI.slam_leap_keep - 2.0)
	e.free()


## 대상: 땅 내려치기 졸병만 — 정예·우두머리, 찌르기(왜군 졸병)는 아님. 값은 데이터에.
func test_targets_and_data() -> void:
	var ai := load("res://data/enemies/enemy_ai.tres") as EnemyAIData
	assert_bool(ai.slam_leap).is_true()
	assert_float(ai.slam_leap_time).is_less(0.6)  # 예고(0.6초)의 끝 몫만
	var src := FileAccess.get_file_as_string("res://scripts/combat/enemy_melee_context.gd")
	assert_bool(src.contains("e.attack.data.kind == EnemyAttackData.Kind.SLAM and e.plain_melee()")).is_true()
	assert_bool(src.contains("not (e.data and (e.data.is_elite or e.data.is_boss))")).is_true()
	assert_int(int((load("res://data/enemies/waegun_soldier.tres") as EnemyData).attack.kind)).is_equal(EnemyAttackData.Kind.THRUST)


## 영웅이 뛰는 줄 한가운데(졸병과 원 가장자리 사이)로 나와 있어도 뚫고 지나가지 않는다 (검토: 끝 자리만 재면 지나쳤다).
func test_does_not_pass_through_hero() -> void:
	for y in [-130.0, -150.0]:
		player.global_position = Vector2.ZERO
		var e := _winding(Vector2(0, -170), Enemy.AI.slam_leap_time)
		player.global_position = Vector2(0, y)
		var end := _leap(e)
		assert_float(end.y).override_failure_message("영웅 %.0f: 끝 %.0f" % [y, end.y]).is_less(y)  # 영웅 앞(위)에 멈춤
		var start_gap := absf(y + 170.0)  # 영웅이 keep보다 가까이 걸어오면 더 다가가지만 않음
		assert_float(end.distance_to(player.global_position)).is_greater_equal(minf(Enemy.AI.slam_leap_keep, start_gap) - 2.0)
		e.free()


## 밀려나 남은 예고가 거의 없어도 한 틀에 날아오지 않는다 (걷기 속도 × slam_leap_speed_mult), 먼 데서 시작해도 slam_leap_max_px만.
func test_speed_and_distance_caps() -> void:
	player.global_position = Vector2.ZERO
	var e := _winding(Vector2(0, -170), 1.0 / 60.0)
	assert_float(EnemySteer.slam_leap(e, e.attack).length()).is_less_equal(e.move_speed * Enemy.AI.slam_leap_speed_mult + 0.01)
	e.attack._timer = Enemy.AI.slam_leap_time
	e.remove_meta(EnemySteer.LEAP_FROM)  # 새 예고처럼
	e.global_position = Vector2(0, -400)
	var end := _leap(e)
	assert_float(end.distance_to(Vector2(0, -400))).is_between(Enemy.AI.slam_leap_max_px - 20.0, Enemy.AI.slam_leap_max_px + 1.0)  # 뛰긴 뛰되 상한까지
	e.free()
