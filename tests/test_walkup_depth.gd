extends GdUnitTestSuite
## 걸어서 시작한 예고는 walkup_depth만큼 더 들어가 친다: 가만히 선 영웅이 찌르기 끝(가장자리)이 아니라 안쪽에 든다.


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _thrust() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.trigger_range = 170.0
	d.windup = 0.6
	d.length = 170.0  # 왜군 병사처럼 사거리 = 찌르기 길이
	d.width = 50.0
	return d


func _hero(at: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = at
	return p


func test_walkup_goes_one_step_deeper() -> void:
	var p := _hero(Vector2(230, 0))
	var a := EnemyAttack.new(_thrust())
	a.ai = EnemyAIData.new()
	a.walkup_bonus = 70.0
	a.tick(0.016, Vector2.ZERO, p)
	assert_float(a.walkup_px).is_equal_approx(60.0 + a.ai.walkup_depth, 0.001)
	p.global_position = Vector2(245, 0)  # 맞고 15px 밀려도
	assert_bool(a.contains(p.global_position)).is_true()


func test_no_depth_when_not_walking() -> void:
	var p := _hero(Vector2(150, 0))
	var a := EnemyAttack.new(_thrust())
	a.ai = EnemyAIData.new()
	a.walkup_bonus = 70.0
	a.tick(0.016, Vector2.ZERO, p)
	assert_float(a.walkup_px).is_equal(0.0)  # 사거리 안에서 시작하면 걷지 않음 (예전 그대로)


func test_default_depth_in_data() -> void:
	var ai := load("res://data/enemies/enemy_ai.tres") as EnemyAIData
	assert_float(ai.walkup_depth).is_equal_approx(30.0, 0.001)
