extends GdUnitTestSuite
## 싸움 시계 (EnemyAttack.now_sec, 18.4 Codex high): 멈춤(패 고르기·배움 묻기·설정·광폭 멈춤 = 트리 paused)과
## 백그라운드 동안은 흐르지 않는다. 예전엔 실제 시각이라 5초 멈춘 뒤 풀자마자 적·우두머리 대기·예고 시각이 한꺼번에 지나 있었다.

var _old := []


func before_test() -> void:
	get_tree().paused = false  # 앞 스위트가 멈춰 둔 채 끝나면 판이 안 시작된 것처럼 보였다 (순서 의존)
	_old = [EnemyAttack.clock, GameSettings.settings_path, GameSettings.title_seen, GameSettings.opening_seen,
		GameSettings.hero_picked, GameSettings.want_stage_list, GameSettings.tutorial_enabled, GameSettings.coach_seen, GameSettings.hero_id]
	EnemyAttack.clock = Callable()


func after_test() -> void:
	get_tree().paused = false
	EnemyAttack.clock = _old[0]
	GameSettings.settings_path = _old[1]
	GameSettings.title_seen = _old[2]
	GameSettings.opening_seen = _old[3]
	GameSettings.hero_picked = _old[4]
	GameSettings.want_stage_list = _old[5]
	GameSettings.tutorial_enabled = _old[6]
	GameSettings.coach_seen = _old[7]
	GameSettings.hero_id = _old[8]


func _main() -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false  # 바로 판
	GameSettings.tutorial_enabled = false
	GameSettings.coach_seen = true
	GameSettings.hero_id = &"yi_sun_sin"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


## 패 고르기처럼 판 중 5초 멈춤 → 풀자마자: 싸움 시계는 멈춘 동안 거의 안 흘렀고, 멈추기 전에 건 우두머리 밀고 당기기 시각
## (BossFrenzyShove: now − 건 시각 ≥ shove_every)이나 막 시작한 예고는 멈춘 5초를 건너뛰지 않는다.
func test_five_second_pause_does_not_count_as_fight_time() -> void:
	var main := _main()
	for i in 3:
		await get_tree().process_frame
	assert_bool(get_tree().paused).override_failure_message("판이 시작되지 않음").is_false()
	var before := EnemyAttack.now_sec()
	get_tree().paused = true  # SealChoice·LessonAsk·SettingsScreen·FrenzyFreeze가 하는 것
	await get_tree().create_timer(5.0, true).timeout
	get_tree().paused = false
	await get_tree().process_frame
	var passed := EnemyAttack.now_sec() - before
	assert_float(passed).override_failure_message("멈춘 5초가 싸움 시간으로 셈: %.2f초" % passed).is_less(0.5)
	main.free()


## 판(main)이 싸움 시계를 붙인다.
func test_main_drives_the_clock() -> void:
	var main := _main()
	await get_tree().process_frame
	assert_bool(FightClock.driving()).is_true()
	assert_object(main.get_node_or_null("FightClock")).is_not_null()
	main.free()
	assert_bool(FightClock.driving()).is_false()


## 흐름: 프레임 delta만큼 (기술 멈춤 time_scale이 걸린 delta 그대로), 백그라운드에서 돌아온 긴 프레임은 MAX_STEP까지만, 음수 없음.
func test_step_counts_frames_and_caps_long_ones() -> void:
	assert_float(FightClock.step(0.016)).is_equal_approx(0.016, 0.0001)
	assert_float(FightClock.step(30.0)).is_equal(FightClock.MAX_STEP)
	assert_float(FightClock.step(-1.0)).is_equal(0.0)


## 늘 늘어나기만: 판이 붙을 때·떨어질 때 시각이 뒤로 가지 않는다 (판 사이·시험 사이에 남은 시각 비교가 깨지지 않게).
func test_never_goes_back_across_drivers() -> void:
	var a := EnemyAttack.now_sec()
	var c: FightClock = FightClock.new()
	add_child(c)
	var b := EnemyAttack.now_sec()
	c._process(0.1)
	var d := EnemyAttack.now_sec()
	c.free()
	var e := EnemyAttack.now_sec()
	assert_float(b).is_greater_equal(a)
	assert_float(d).is_greater_equal(b + 0.09)
	assert_float(e).is_greater_equal(d)


## 시뮬·시험의 결정적 시계가 있으면 그것이 먼저 (test_no_wall_clock_in_fight 규칙 그대로).
func test_sim_clock_wins() -> void:
	var c: FightClock = auto_free(FightClock.new())
	add_child(c)
	EnemyAttack.clock = func() -> float: return 42.0
	assert_float(EnemyAttack.now_sec()).is_equal(42.0)
