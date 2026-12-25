extends GdUnitTestSuite
## 당겨진 뒤 타 셈 (BotPull)과 재기용 바닥 (BossFrameRead.raised).


func test_key_tells_cut_from_full() -> void:
	assert_str(BotPull.key("waki", "세 자락", 0.45, 0.9, false)).is_equal("waki:세 자락#90|cut|")
	assert_str(BotPull.key("waki", "세 자락", 0.9, 0.9, true)).is_equal("waki:세 자락#90|full|f")


func test_floor_never_passes_the_written_tell() -> void:
	assert_float(BossFrameRead.raised(0.45, 0.9, 0.6)).is_equal_approx(0.6, 0.001)
	assert_float(BossFrameRead.raised(0.45, 0.55, 0.6)).is_equal_approx(0.55, 0.001)  # 원래 값까지만
	assert_float(BossFrameRead.raised(0.45, 0.35, 0.6)).is_equal_approx(0.45, 0.001)  # 예전 그대로
	assert_float(BossFrameRead.raised(0.45, 0.9, 0.0)).is_equal_approx(0.45, 0.001)  # 끔


func test_one_move_only() -> void:
	assert_float(BossFrameRead.floor_for("가", "가", 0.6)).is_equal(0.6)
	assert_float(BossFrameRead.floor_for("나", "가", 0.6)).is_equal(0.0)
	assert_float(BossFrameRead.floor_for("나", "", 0.6)).is_equal(0.6)


func test_hit_lands_on_the_right_blow() -> void:
	BotPull.reset()
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.id = &"b"
	e.data.is_boss = true
	var d := EnemyAttackData.new()
	d.windup = 0.9
	e.attack = EnemyAttack.new(d)
	var a := e.attack
	a.state = EnemyAttack.State.WINDUP
	a.windup_serial = 1
	a._chain_hit = true
	a._windup_total = 0.45
	a._timer = 0.0
	a.set_meta(BossFrameRead.PULLED, [1, 0.9])
	BotPull.watch([e])
	BotPull.watch([e])  # 같은 예고는 한 번만
	BotPull.on_hit(e, "attack", 10)
	a.windup_serial = 2
	a._chain_hit = false
	a._windup_total = 0.9
	a._timer = 0.8
	BotPull.watch([e])
	BotPull.on_hit(e, "mark", 5)  # 새 예고가 아직 많이 남았다: 앞 타의 것
	BotPull.on_hit(null, "contact", 3)
	var t: Array = (BotPull.c["tail"] as Dictionary).values()[0]
	assert_int((BotPull.c["tail"] as Dictionary).size()).is_equal(1)
	assert_str(String((BotPull.c["tail"] as Dictionary).keys()[0])).contains("#90|cut|")
	assert_array(t.slice(0, 3)).is_equal([1, 1, 15])
	assert_array(BotPull.c["boss"]).is_equal([2, 15])
	assert_array(BotPull.c["fight"]).is_equal([3, 18])
	BotPull.reset()


func test_only_the_second_and_third_thrust_get_longer() -> void:
	var d := (load(BotPull.SPEAR) as EnemyData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as EnemyData
	BotPull.lengthen(d, 0.6)
	var one: EnemyAttackData = d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.draw_name == "3단 찌르기")[0]
	assert_float(one.windup).is_equal_approx(0.8, 0.001)
	assert_float(one.follow_up.windup).is_equal_approx(0.6, 0.001)
	assert_float(one.follow_up.follow_up.windup).is_equal_approx(0.6, 0.001)
	assert_object(one.follow_up.follow_up.follow_up).is_null()
	assert_int(one.follow_up.damage).is_equal(20)
	assert_float((load(BotPull.SPEAR) as EnemyData).patterns[1].follow_up.windup).is_equal_approx(0.45, 0.001)  # 게임 데이터는 그대로
