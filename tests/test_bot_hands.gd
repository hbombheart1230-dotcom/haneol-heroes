extends GdUnitTestSuite
## 손 봇 (HH_BOT, 12-22) 고정 상황 시험: 답을 손으로 아는 판단만. 실제 게임 판정 모양(EnemyAttack.contains)을 쓰되 물리는 돌리지 않는다
## (걷기·내닫기 '판단'의 시험 — 실제 걸음이 빠져나가는지는 판 [bot] 줄의 walk_ok·slack 칸으로 본다).

const SPEED := 340.0
const ACCEL := 0.025


func _circle(radius: float) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.radius = radius
	var a := EnemyAttack.new(d)
	a.aim_origin = Vector2.ZERO
	a.aim_dir = Vector2.RIGHT
	return a


func test_lone_circle_walkable_walks() -> void:
	var a := _circle(150.0)  # 영웅은 중심에서 100 — 60px 남짓 걸으면 밖, 예고 1초면 넉넉
	var c := BotWalkOut.choose(a, Vector2(0, 100), 1.0, SPEED, ACCEL, true)
	assert_str(c["plan"]).is_equal("walk")
	assert_float(c["dist"]).is_between(50.0, 62.0)
	assert_bool(a.contains(Vector2(0, 100) + (c["dir"] as Vector2) * (float(c["dist"]) + BotWalkOut.MARGIN))).is_false()


func test_big_or_fast_circle_dashes() -> void:
	var big := _circle(900.0)  # 800px 넘게 걸어야 함 — 0.6초로는 못 나감
	assert_str(BotWalkOut.choose(big, Vector2(0, 100), 0.6, SPEED, ACCEL, true)["plan"]).is_equal("dash")
	var fast := _circle(150.0)  # 걸을 거리는 짧지만 남은 예고 0.1초
	assert_str(BotWalkOut.choose(fast, Vector2(0, 100), 0.1, SPEED, ACCEL, true)["plan"]).is_equal("dash")


func test_walk_off_dashes_in_both() -> void:
	assert_str(BotWalkOut.choose(_circle(150.0), Vector2(0, 100), 1.0, SPEED, ACCEL, false)["plan"]).is_equal("dash")
	assert_str(BotWalkOut.choose(_circle(900.0), Vector2(0, 100), 0.6, SPEED, ACCEL, false)["plan"]).is_equal("dash")


func test_shot_never_walks() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOOT
	var a := EnemyAttack.new(d)
	assert_str(BotWalkOut.choose(a, Vector2(0, 100), 1.0, SPEED, ACCEL, true)["plan"]).is_equal("dash")


func test_ring_hole_walks_inward() -> void:
	var a := _circle(300.0)
	a.data.ring_inner = 120.0  # 속 빈 고리: 영웅이 140에 있으면 안쪽 테가 가깝다
	var c := BotWalkOut.choose(a, Vector2(140, 0), 1.0, SPEED, ACCEL, true)
	assert_str(c["plan"]).is_equal("walk")
	assert_float((c["dir"] as Vector2).x).is_less(0.0)


func test_other_telegraph_blocks_exit() -> void:
	var a := _circle(150.0)
	var o := _circle(200.0)
	o.aim_origin = Vector2(0, 300)  # 아래쪽 나갈 곳을 덮는 다른 예고 (예고 중)
	o.state = EnemyAttack.State.WINDUP
	var c := BotWalkOut.choose(a, Vector2(0, 100), 1.0, SPEED, ACCEL, true, [a, o])
	assert_bool(o.contains(Vector2(0, 100) + (c["dir"] as Vector2) * (float(c["dist"]) + BotWalkOut.MARGIN))).is_false()


func test_counter_on_casts_off_does_not() -> void:
	assert_bool(SimSkilled.decide(true, true, 0.4, 0.3)).is_true()
	assert_bool(SimSkilled.decide(false, true, 0.4, 0.3)).is_false()
	assert_bool(SimSkilled.decide(true, true, 0.1, 0.3)).is_false()  # 사람 반응 전
	assert_bool(SimSkilled.decide(true, false, 0.4, 0.3)).is_false()


func test_counter_default_off() -> void:
	assert_bool(SimSkilled.on).is_false()  # 원본(b0c95ea71)은 HH_BOT 없어도 켜짐 — 여기선 꺼짐


func test_bot_rng_same_seed_same_values() -> void:
	BotRng.game_seed = 11
	var a := [BotRng.f(&"react", [3, 1]), BotRng.f(&"edge", [3, 1]), BotRng.f(&"counter", [2])]
	BotRng.f(&"pad", [9])  # 다른 판단을 더 굴려도
	var b := [BotRng.f(&"react", [3, 1]), BotRng.f(&"edge", [3, 1]), BotRng.f(&"counter", [2])]
	assert_array(b).is_equal(a)
	BotRng.game_seed = 18
	assert_float(BotRng.f(&"react", [3, 1])).is_not_equal(a[0])
	assert_float(BotRng.f(&"react", [3, 2])).is_not_equal(BotRng.f(&"react", [3, 1]))


func test_bot_rng_does_not_touch_fight_rng() -> void:
	FightRng.seed_run(77)
	var want := [FightRng.f(), FightRng.f(), FightRng.f()]
	FightRng.seed_run(77)
	var got := []
	for i in 3:
		for k in 7:
			BotRng.f(&"pad", [i, k])
		got.append(FightRng.f())
	assert_array(got).is_equal(want)


func test_walk_out_avoids_boss_mark() -> void:
	var a := _circle(150.0)
	var m: BossMark = auto_free(BossMark.new())
	m.data = BossMarkData.new()
	m.data.radius = 80.0
	m.process_mode = Node.PROCESS_MODE_DISABLED  # 주인 없는 표시가 스스로 지워지지 않게 (판단만 시험)
	add_child(m)
	m.global_position = Vector2(0, 200)  # 아래쪽 나갈 곳에 함께 터지는 표시
	var c := BotWalkOut.choose(a, Vector2(0, 100), 1.0, SPEED, ACCEL, true, [a], [m])
	assert_str(c["plan"]).is_equal("walk")
	var end := Vector2(0, 100) + (c["dir"] as Vector2) * (float(c["dist"]) + BotWalkOut.MARGIN)
	assert_bool(m.contains(end)).is_false()
	assert_bool(a.contains(end)).is_false()
