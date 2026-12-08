extends GdUnitTestSuite
## 내닫기 따라 하기 (노량 검은 닌자, DashCopyData·EnemyDashCopy): 가까운 영웅이 내닫으면 delay초 뒤 같은 방향·같은 거리로 내닫음,
## 멀면·쿨 중·예고 중이면 안 함. 명량 검은 닌자는 예전 그대로 (노량만 사본).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const NORYANG := preload("res://data/enemies/noryang_dark_ninja.tres")
const MYEONG := preload("res://data/enemies/myeong_dark_ninja.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.dash_distance = 240.0
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)


func _ninja(at: Vector2) -> Array:
	var e := sp.spawn_at(NORYANG, at)
	e.set_physics_process(false)
	var n := e.get_node(String(EnemyDashCopy.NODE)) as EnemyDashCopy
	n.set_physics_process(false)
	return [e, n]


func _run(n: EnemyDashCopy, secs: float) -> void:
	var t := 0.0
	while t < secs:
		n._physics_process(1.0 / 60.0)
		t += 1.0 / 60.0


func test_only_noryang_copy_has_it() -> void:
	assert_object(NORYANG.dash_copy).is_not_null()
	assert_object(MYEONG.dash_copy).is_null()
	assert_int(NORYANG.max_hp).is_equal(MYEONG.max_hp)  # 능력치 그대로


func test_copies_hero_dash_after_delay() -> void:
	player.global_position = Vector2.ZERO
	var en: Array = _ninja(Vector2(0, -250))
	var e: Enemy = en[0]
	var n: EnemyDashCopy = en[1]
	var start := e.global_position
	player.dash_started.emit(Vector2.RIGHT)
	_run(n, NORYANG.dash_copy.delay * 0.5)
	assert_vector(e.global_position).is_equal(start)  # 아직
	_run(n, NORYANG.dash_copy.delay * 0.5 + NORYANG.dash_copy.duration + 0.05)
	assert_float(e.global_position.x - start.x).is_equal_approx(240.0, 6.0)
	assert_float(e.global_position.y).is_equal_approx(start.y, 1.0)
	assert_int(n.copies).is_equal(1)


func test_far_or_cooling_does_not_copy() -> void:
	player.global_position = Vector2.ZERO
	var en: Array = _ninja(Vector2(0, -800))
	var n: EnemyDashCopy = en[1]
	player.dash_started.emit(Vector2.RIGHT)
	_run(n, 0.6)
	assert_int(n.copies).is_equal(0)  # 멀다
	(en[0] as Enemy).global_position = Vector2(0, -200)
	player.dash_started.emit(Vector2.RIGHT)
	_run(n, 0.6)
	assert_int(n.copies).is_equal(1)
	player.dash_started.emit(Vector2.LEFT)
	_run(n, 0.6)
	assert_int(n.copies).is_equal(1)  # 쿨


func test_windup_skips() -> void:
	player.global_position = Vector2.ZERO
	var en: Array = _ninja(Vector2(0, -200))
	var e: Enemy = en[0]
	var n: EnemyDashCopy = en[1]
	player.dash_started.emit(Vector2.RIGHT)
	e.attack.state = EnemyAttack.State.WINDUP
	_run(n, 0.6)
	assert_int(n.copies).is_equal(0)
	e.attack.state = EnemyAttack.State.READY


func test_stun_mid_dash_stops() -> void:  # 내닫는 중 기절하면 멈춤 (독립 검토)
	player.global_position = Vector2.ZERO
	var en: Array = _ninja(Vector2(0, -200))
	var e: Enemy = en[0]
	var n: EnemyDashCopy = en[1]
	player.dash_started.emit(Vector2.RIGHT)
	_run(n, NORYANG.dash_copy.delay + NORYANG.dash_copy.duration * 0.3)
	var at := e.global_position
	e._stun_left = 1.0
	_run(n, NORYANG.dash_copy.duration)
	assert_vector(e.global_position).is_equal(at)
	e._stun_left = 0.0
