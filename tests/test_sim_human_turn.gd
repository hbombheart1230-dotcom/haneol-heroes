extends GdUnitTestSuite
## 사람 닮은 봇 6번 (SimHuman.believed_pos, 메인 12-06): 예고가 도중에 꺾이면 다시 반응 지연이 지나기 전까지는 처음 본 줄로 맞을지 본다.


func _attack() -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	d.windup = 1.0
	d.trigger_range = 999.0
	var a := EnemyAttack.new(d)
	var p: Player = auto_free(Player.new())
	p.global_position = Vector2(300, 0)
	a.begin_windup(Vector2.ZERO, p)
	return a


func after() -> void:
	SimHuman.reset()


## 꺾이지 않았으면 그대로 (난수도 안 씀).
func test_no_turn_keeps_position() -> void:
	var a := _attack()
	SimHuman._seen_dir[a] = a.aim_dir
	var p := Vector2(200, 50)
	assert_vector(SimHuman.believed_pos(a, p)).is_equal(p)
	assert_bool(SimHuman._turn.has(a)).is_false()


## 꺾인 직후엔 처음 본 줄 기준 자리, 다시 반응 지연이 지나면 새 줄 그대로.
func test_turn_needs_a_second_reaction() -> void:
	var a := _attack()
	SimHuman._seen_dir[a] = a.aim_dir  # 오른쪽
	a.aim_dir = a.aim_dir.rotated(deg_to_rad(30.0))
	var p := a.aim_origin + a.aim_dir * 200.0  # 꺾인 줄 위
	var q := SimHuman.believed_pos(a, p)
	assert_vector(q).is_equal_approx(a.aim_origin + Vector2.RIGHT * 200.0, Vector2(0.5, 0.5))  # 처음 본 줄 위로 보임
	for i in 30:  # 0.5초 (반응 지연 최대 0.45초보다 길게)
		a.tick(1.0 / 60.0, Vector2.ZERO, null)
	assert_vector(SimHuman.believed_pos(a, p)).is_equal(p)
	assert_vector(SimHuman._seen_dir[a]).is_equal_approx(a.aim_dir, Vector2(0.001, 0.001))
