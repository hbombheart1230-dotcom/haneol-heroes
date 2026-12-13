extends GdUnitTestSuite
## 우두머리급 몸 움직임 (BossMotion·BossMotionData, 손맛 연구 12-08): 예고 휘기·회복 버팀·세기. 그림만이라 계산만 본다.


func _d() -> BossMotionData:
	return BossMotionData.get_default()


func test_wind_reaches_hold_at_apex_then_creeps_to_one() -> void:
	var d := _d()
	assert_float(BossMotion.wind(0.0, d)).is_equal_approx(0.0, 0.0001)
	assert_float(BossMotion.wind(d.apex, d)).is_equal_approx(d.hold_at, 0.0001)
	assert_float(BossMotion.wind(1.0, d)).is_equal_approx(1.0, 0.0001)
	var prev := -1.0
	for i in 21:
		var w := BossMotion.wind(i / 20.0, d)
		assert_bool(w >= prev).is_true()  # 되돌아가지 않는다
		prev = w
	# 앞쪽은 곧은 진행보다 빨리 올라간다 (예비 동작을 빨리 치켜듦)
	assert_bool(BossMotion.wind(d.apex * 0.5, d) > d.apex * 0.5).is_true()


func test_recover_holds_follow_through_then_ends_at_one() -> void:
	var d := _d()
	assert_float(BossMotion.recover(d.follow_hold * 0.9, d)).is_equal_approx(0.0, 0.0001)
	assert_float(BossMotion.recover(1.0, d)).is_equal_approx(1.0, 0.0001)
	assert_float(BossMotion.lunge(10.0, 1.0, d)).is_equal_approx(0.0, 0.0001)  # 회복 끝엔 제자리
	assert_float(BossMotion.lunge(d.lunge_out, 0.0, d)).is_equal_approx(1.0, 0.0001)


func test_weight_only_for_boss_tier() -> void:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	assert_float(BossMotion.weight(e)).is_equal_approx(_d().grunt_mult, 0.0001)  # 졸병·정예는 작게 (12-09 생기)
	e.data.boss_feel = BossFeelData.new()
	assert_float(BossMotion.weight(e)).is_equal_approx(_d().mid_mult, 0.0001)
	e.data.is_boss = true
	assert_float(BossMotion.weight(e)).is_equal(1.0)


func test_trash_pose_is_unchanged() -> void:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	var p := BossMotion.pose(e)
	assert_vector(p[0]).is_equal(Vector2.ONE)
	assert_vector(p[1]).is_equal(Vector2.ZERO)
