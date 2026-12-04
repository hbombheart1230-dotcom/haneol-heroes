extends GdUnitTestSuite
## 걸으며 하는 예고가 영웅을 따라가다 치기 walkup_lock초 전에 굳는다 (사용자 결정 2026-12-02 안 '가', EnemyWalkup).


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _thrust() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.trigger_range = 170.0
	d.windup = 0.6
	d.length = 200.0
	d.width = 50.0
	return d


func _start(p: Player, lock: float = 0.3) -> EnemyAttack:
	var a := EnemyAttack.new(_thrust())
	a.ai = EnemyAIData.new()
	a.ai.walkup_lock = lock
	a.ai.walkup_depth = 0.0  # 아래 수치는 덤 걸음 없이 (덤 걸음은 test_depth_is_kept)
	a.walkup_bonus = 70.0
	a.tick(0.016, Vector2.ZERO, p)
	return a


func _hero(at: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = at
	return p


## 굳기 전: 영웅이 물러서도(밀어내며 뒷걸음) 예고가 따라가 그 자리에 친다. 예전(굳은 도착 자리)이면 빗나갔을 자리.
func test_tracks_hero_until_lock() -> void:
	var p := _hero(Vector2(230, 0))
	var a := _start(p)
	assert_vector(a.aim_origin).is_equal(Vector2(60, 0))  # 시작은 예전과 같음
	p.global_position = Vector2(270, 0)
	a.tick(0.016, Vector2.ZERO, p)  # 몸은 밀려 제자리
	assert_bool(a.contains(p.global_position)).is_true()
	assert_float(p.global_position.x - 60.0).is_greater(_thrust().length)  # 예전처럼 도착 자리(60)에 굳었으면 닿지 않는 거리
	p.global_position = Vector2(230, 60)  # 옆으로
	a.tick(0.016, Vector2.ZERO, p)
	assert_bool(a.contains(p.global_position)).is_true()


## 굳은 뒤(남은 예고 ≤ lock): 움직이면 피한다 (반응 창 = lock초).
func test_locks_before_strike() -> void:
	var p := _hero(Vector2(230, 0))
	var a := _start(p)
	while a.windup_left() > 0.3:
		a.tick(0.016, Vector2.ZERO, p)
	var origin := a.aim_origin
	var dir := a.aim_dir
	p.global_position = Vector2(230, 120)
	a.tick(0.016, Vector2.ZERO, p)
	assert_vector(a.aim_origin).is_equal(origin)
	assert_vector(a.aim_dir).is_equal(dir)
	assert_bool(a.contains(p.global_position)).is_false()


## 멀리 달아나면 못 쫓는다: 몸에서 남은 걸음 + walkup_bonus까지만.
func test_tracking_is_bounded() -> void:
	var p := _hero(Vector2(230, 0))
	var a := _start(p)
	p.global_position = Vector2(900, 0)
	a.tick(0.016, Vector2.ZERO, p)
	assert_float(a.aim_origin.x).is_less_equal(60.0 + 70.0 + 0.01)
	assert_bool(a.contains(p.global_position)).is_false()


## 걷지 않는 예고(사거리 안에서 시작)는 따라가지 않는다 (예전 그대로).
func test_no_tracking_without_walkup() -> void:
	var p := _hero(Vector2(150, 0))
	var a := _start(p)
	assert_float(a.walkup_px).is_equal(0.0)
	var origin := a.aim_origin
	p.global_position = Vector2(150, 80)
	a.tick(0.016, Vector2.ZERO, p)
	assert_vector(a.aim_origin).is_equal(origin)


## 지금 코드의 덤 걸음(walkup_depth): 따라가는 동안에도 시작 때의 영웅 앞 거리를 지킨다 (영웅이 안 움직이면 자리 그대로).
func test_depth_is_kept() -> void:
	var p := _hero(Vector2(230, 0))
	var a := EnemyAttack.new(_thrust())
	a.ai = EnemyAIData.new()
	a.walkup_bonus = 70.0
	a.tick(0.016, Vector2.ZERO, p)
	var origin := a.aim_origin
	assert_vector(origin).is_equal(Vector2(60.0 + a.ai.walkup_depth, 0))
	a.tick(0.016, Vector2.ZERO, p)
	assert_vector(a.aim_origin).is_equal(origin)


## 따라가는 동안 멀리 벗어난 것은 피함으로 세지 않는다 (다시 따라붙어 친 예고가 '피함'이 되던 것, 검토).
func test_no_evade_while_chasing() -> void:
	var p := _hero(Vector2(230, 0))
	var a := _start(p)
	a.tick(0.016, Vector2.ZERO, p)
	p.global_position = Vector2(900, 0)
	a.tick(0.016, Vector2.ZERO, p)
	assert_bool(a._evaded).is_false()
	p.global_position = Vector2(230, 0)
	a.tick(0.016, Vector2.ZERO, p)
	assert_bool(a.contains(p.global_position)).is_true()


## 앞질러 겨누는 적은 따라가면서도 영웅이 가는 쪽 앞을 겨눈다.
func test_lead_is_kept_while_chasing() -> void:
	var p := _hero(Vector2(230, 0))
	var a := _start(p)
	a.lead_k = 1.0
	a.lead_max = 200.0
	p.velocity = Vector2(0, 100)
	a.tick(0.016, Vector2.ZERO, p)
	assert_float(a.target_point.y).is_greater(30.0)


## 기본 데이터: 치기 0.3초 전에 굳는다.
func test_default_lock_in_data() -> void:
	var ai := load("res://data/enemies/enemy_ai.tres") as EnemyAIData
	assert_float(ai.walkup_lock).is_equal_approx(0.3, 0.001)
