extends GdUnitTestSuite
## 싸움 읽기 공용 자리 (12-20): 적장 셈이 FightSense와 같고, 봇과 같은 붐빔 몫·화면 기준을 쓴다.


func after_test() -> void:
	EnemyAttack.clock = Callable()


func test_commander_math_is_the_shared_math() -> void:
	var d := CommanderBrain.data()
	for n in [0, 17, 900, 12345]:
		assert_float(CommanderBrain.roll(3, n)).is_equal(FightSense.roll(3, n))
		assert_float(CommanderBrain.react_time(3, n, d)).is_equal(FightSense.react_time(3, n, d.react_min, d.react_max))
		for w in [1, 3, 9]:
			assert_bool(CommanderBrain.misses(3, n, w, d)).is_equal(FightSense.misses(3, n, FightSense.crowd_share(0.0, d.load_miss, w, d.load_miss_cap)))


func test_crowd_share_matches_bot_formula() -> void:
	assert_float(FightSense.crowd_share(0.2, SimHuman.CROWD, 1, SimHuman.MISS_CAP)).is_equal_approx(0.2, 0.0001)
	assert_float(FightSense.crowd_share(0.2, SimHuman.CROWD, 4, SimHuman.MISS_CAP)).is_equal_approx(0.2 + 3 * SimHuman.CROWD, 0.0001)
	assert_float(FightSense.crowd_share(0.7, SimHuman.CROWD, 30, SimHuman.MISS_CAP)).is_equal(SimHuman.MISS_CAP)


func test_react_left_on_one_clock_and_new_cue_after_gap() -> void:
	var t := [10.0]
	EnemyAttack.clock = func() -> float: return t[0]
	var o := auto_free(Node.new()) as Node
	var first := FightSense.react_left(o, &"k", 5, 0.25, 0.45, 0.0)
	assert_float(first).is_between(0.25, 0.45)
	t[0] = 10.05
	assert_float(FightSense.react_left(o, &"k", 5, 0.25, 0.45, 0.0)).is_equal_approx(first - 0.05, 0.0001)
	t[0] = 11.0  # 오래 못 봄 → 새 계기
	assert_float(FightSense.react_left(o, &"k", 5, 0.25, 0.45, 0.0)).is_greater(0.2)
	assert_float(FightSense.react_left(o, &"m", 5, 0.25, 0.45, 1.0)).is_equal(-1.0)  # 몫 1 = 늘 놓침


func test_once_per_cue() -> void:
	var o := auto_free(Node.new()) as Node
	assert_bool(FightSense.once(o, &"b", 3.0)).is_true()
	assert_bool(FightSense.once(o, &"b", 3.0)).is_false()
	assert_bool(FightSense.once(o, &"b", 4.0)).is_true()


func test_on_screen_unmeasured_without_spawner() -> void:
	assert_int(FightSense.on_screen(null, Vector2.ZERO)).is_equal(-1)


func test_off_tick_starts_respect_the_cap() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	var saved := EnemyAttack.active_windups
	EnemyAttack.active_windups = EnemyAttack.max_concurrent
	assert_bool(EnemyAttackPhase.gates_open(a, Vector2.ZERO)).is_false()  # 맞춰 덤비기·끝 자리 내려치기도 상한에서 멈춘다
	EnemyAttack.active_windups = 0
	a.big_defer = func() -> bool: return true
	assert_bool(EnemyAttackPhase.gates_open(a, Vector2.ZERO)).is_false()  # 우두머리 큰 한 방 미루기도 (예전 사본은 안 봄)
	a.big_defer = Callable()
	assert_bool(EnemyAttackPhase.gates_open(a, Vector2.ZERO)).is_true()
	EnemyAttack.active_windups = saved
