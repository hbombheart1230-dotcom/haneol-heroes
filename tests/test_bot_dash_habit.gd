extends GdUnitTestSuite
## 봇 18 (12-25): 내닫기 버릇 (BotDashHabit)과 맞은 까닭 셈 (BotHitWhy). 앞 봇은 이 칸이 없어 그대로다.


func test_only_bot18_has_the_cells_and_the_name() -> void:
	assert_str(BotHands.base_of("v18persona7")).is_equal("persona7")
	assert_str(BotHands.hand_of("v18panel", 11, 3)).is_equal("v18persona0")
	assert_bool(BotHands.refuses("v18persona7", "res://tools/sim/game_autopilot.gd")).is_false()
	for h: String in ["human", "persona0", "persona21"]:
		assert_bool(BotProfile.of(h).has("keep_u")).is_false()


func test_parts_can_be_switched_one_by_one() -> void:
	assert_array(Array(BotDashHabit.parts_of(""))).is_equal(["keep", "leave", "flee"])
	assert_array(Array(BotDashHabit.parts_of("flee"))).is_equal(["flee"])
	assert_array(Array(BotDashHabit.parts_of("flee.keep"))).is_equal(["keep", "flee"])
	assert_array(Array(BotDashHabit.parts_of("none"))).is_empty()


func test_kept_charges_span_the_rule() -> void:
	assert_int(BotDashHabit.kept(0.0, 4)).is_equal(0)
	assert_int(BotDashHabit.kept(1.0, 4)).is_equal(3)  # 가득일 때만
	assert_int(BotDashHabit.kept(1.0, 2)).is_equal(1)
	assert_str(BotDashHabit.use(1, 0, false)).is_equal("go")
	assert_str(BotDashHabit.use(2, 2, true)).is_equal("")
	assert_str(BotDashHabit.use(0, 0, true)).is_equal("press")
	assert_str(BotDashHabit.use(0, 0, false)).is_equal("")


func test_window_only_grows() -> void:
	assert_vector(BotDashHabit.window(Vector2(130, 320), 587.0)).is_equal(Vector2(130, 587))
	assert_vector(BotDashHabit.window(Vector2(280, 470), 320.0)).is_equal(Vector2(280, 470))


## 기준 여덟의 폭이 넓다: 한 버릇에 몰리지 않는다 (사용자 한 사람 값에 맞추지 않음).
func test_panel_is_spread() -> void:
	for k: String in BotDashHabit.AXES:
		var a: Array = BotDashHabit.AXES[k]
		var v: Array = BotPersona.PANEL.map(func(i: int) -> float: return (BotPersona.axis_of(i, k, a) - float(a[0])) / (float(a[1]) - float(a[0])))
		assert_float(float(v.max()) - float(v.min())).override_failure_message("%s %s" % [k, v]).is_greater(0.4)


func test_why_names_the_reason() -> void:
	var inf := {"missed": false, "notice": 1.0, "plan": "dash"}
	assert_str(BotHitWhy.why({}, 2.0)).is_equal("none")
	assert_str(BotHitWhy.why(inf, 0.5)).is_equal("late")
	assert_str(BotHitWhy.why(inf, 2.0)).is_equal("wait")
	for x: Array in [["", "calm"], ["dashed", "dashed"], ["walk", "walk"], ["now", "walk"]]:
		inf["plan"] = x[0]
		assert_str(BotHitWhy.why(inf, 2.0)).is_equal(x[1])
	inf["no_dash"] = true
	assert_str(BotHitWhy.why(inf, 2.0)).is_equal("empty")
	inf["missed"] = true
	assert_str(BotHitWhy.why(inf, 2.0)).is_equal("missed")
	inf["misread"] = true
	assert_str(BotHitWhy.why(inf, 2.0)).is_equal("misread")


func test_calm_is_split() -> void:
	assert_str(BotHitWhy.calm(true, 0.1, 0.0)).is_equal("calm_in")
	assert_str(BotHitWhy.calm(false, 0.1, 90.0)).is_equal("calm_dash")
	assert_str(BotHitWhy.calm(false, 5.0, 90.0)).is_equal("calm_walk")
	assert_str(BotHitWhy.calm(false, 5.0, 5.0)).is_equal("calm_still")


func test_side_of_a_dash() -> void:
	assert_int(BotHitWhy.side(Vector2.RIGHT, Vector2(100, 10))).is_equal(4)
	assert_int(BotHitWhy.side(Vector2.LEFT, Vector2(100, 10))).is_equal(5)
	assert_int(BotHitWhy.side(Vector2.UP, Vector2(100, 10))).is_equal(6)


## 맞으면 알아챈 뒤 한 번 빠진다. 빈칸이면 (모르고 누른 사람) 안 나가고 손가락만 묶인다.
func test_flees_once_after_a_hit_and_a_dry_press_costs_time() -> void:
	var keep := BotHands.P
	BotHands.P = BotProfile.of("human")
	for k: String in BotDashHabit.AXES:
		BotHands.P[k] = 1.0
	BotHands.P["leave_p"] = 0.0
	BotDashHabit.reset()
	var p: Player = auto_free(Player.new())
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2(80, 0)
	var bot := StageSim.new(self)
	bot.player = p
	bot.caster = auto_free(SkillCaster.new())
	bot.caster.player = p
	var was := BotMood._hit_at
	BotMood._hit_at = 10.0
	assert_str(BotDashHabit.tick(bot, e, null, [], "", true, 10.02)).is_equal("")  # 아직 못 알아챔
	assert_str(BotDashHabit.tick(bot, e, null, [], "walk", true, 10.6)).is_equal("")  # 피하는 중이면 맡지 않음
	assert_str(BotDashHabit.tick(bot, e, null, [], "", true, 10.6)).is_equal("dash")
	assert_float(p._dash_dir.x).is_less(0.0)
	assert_int(BotDashHabit.c["flee"]).is_equal(1)
	p._dash_time_left = 0.0
	assert_str(BotDashHabit.tick(bot, e, null, [], "", true, 11.0)).is_equal("")  # 한 번만
	p.dash.charges = 0
	p._since_dash_start = INF
	BotMood._hit_at = 20.0
	BotDashHabit.tick(bot, e, null, [], "", true, 20.01)
	assert_str(BotDashHabit.tick(bot, e, null, [], "", true, 20.6)).is_equal("")
	assert_int(BotDashHabit.c["blocked"]).is_equal(1)
	assert_bool(BotDashHabit.busy(20.7)).is_true()
	assert_bool(BotDashHabit.busy(20.8)).is_false()
	BotMood._hit_at = was
	BotHands.P = keep
	BotDashHabit.reset()


## 몇 번째 판이든 같은 칸 번호 (판 시계는 판 사이에 이어 흐른다).
func test_slot_does_not_depend_on_which_game_it_is() -> void:
	for t: int in [0, 1, 23, 24, 25, 601, 9999]:
		@warning_ignore("integer_division")
		var first := (t * 1000 / 60 + 10000) / 1000.0
		@warning_ignore("integer_division")
		var later := ((t + 12345) * 1000 / 60 + 10000) / 1000.0
		assert_int(BotDashHabit.ticks_of(first)).is_equal(t)
		assert_int(BotDashHabit.slot_of(later, 12345)).is_equal(BotDashHabit.slot_of(first, 0))
