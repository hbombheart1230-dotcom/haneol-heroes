extends GdUnitTestSuite
## 봇 25의 어림 (BotGuess)과 손의 셈 (BotLiftCount), 관문의 size 갈래.

const DT := 1.0 / 60.0

var _on: bool


func before_test() -> void:
	_on = BotGuess.ON
	BotGuess.reset()


func after_test() -> void:
	BotSwap.back_to(0)
	SimWorld.body_shake = 0.0
	BotGuess.ON = _on
	BotGuess.reset()
	BotLiftCount.reset()


func _arrow() -> EnemyArrow:
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.speed = 800.0
	a.direction = Vector2.RIGHT
	add_child(a)
	a.set_physics_process(false)
	return a


func test_off_reads_the_game_values() -> void:
	assert_bool(BotGuess.ON).is_false()
	var a := _arrow()
	var p: Player = auto_free(Player.new())
	assert_float(BotGuess.speed(a)).is_equal(800.0)
	assert_float(BotGuess.wide(a, p)).is_equal(a.radius + a.player_radius)
	assert_str(BotVersion.pick("", "HH_BOT_GUESS", true, true, true, true)).is_equal("")
	assert_str(BotVersion.pick("", "HH_BOT_GUESS", true, true, true, true, true)).is_equal("1")


## 빠르기와 방향은 두 번 본 자리에서만 나온다: 화살이 가진 값을 바꿔도 답이 같다.
func test_motion_comes_from_two_looks() -> void:
	BotGuess.ON = true
	var a := _arrow()
	BotGuess.note(a, 1.0)
	assert_bool(BotGuess.known(a)).is_false()
	a.global_position += Vector2(0, 800.0 * DT)
	BotGuess.note(a, 1.0 + DT)
	assert_bool(BotGuess.known(a)).is_true()
	a.speed = 5.0
	a.direction = Vector2.LEFT
	assert_float(BotGuess.speed(a)).is_equal_approx(800.0, 0.5)
	assert_vector(BotGuess.dir(a)).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)


## 폭은 그려진 크기다: 판정 반지름을 바꿔도 같고, 그림이 커지면 넓어진다.
func test_width_is_the_drawn_width() -> void:
	BotGuess.ON = true
	var a := _arrow()
	var p: Player = auto_free(Player.new())
	var w := BotGuess.wide(a, p)
	a.radius = 90.0
	a.player_radius = 90.0
	assert_float(BotGuess.wide(a, p)).is_equal(w)
	assert_float(w).is_equal(15.0 + p.body_radius)
	a.visual_scale = 1.6
	assert_float(BotGuess.wide(a, p)).is_equal_approx(24.0 + p.body_radius, 0.001)
	a.look = ShotLookData.new()
	assert_float(BotGuess.drawn_half(a)).is_equal_approx(8.0 * 1.6, 0.001)


## 닿으면 아픈 적은 닿아 다쳐 본 종류뿐이다.
func test_a_body_is_sore_only_after_it_hurt() -> void:
	BotGuess.ON = true
	var one := _enemy(&"a", 30)
	var two := _enemy(&"b", 30)
	assert_bool(BotGuess.sore(one)).is_false()
	BotGuess.felt(one)
	assert_bool(BotGuess.sore(one)).is_true()
	assert_bool(BotGuess.sore(two)).is_false()
	one.contact_damage = 0
	assert_bool(BotGuess.sore(one)).is_true()
	BotGuess.reset()
	assert_bool(BotGuess.sore(one)).is_false()


func _enemy(id: StringName, hurts: int) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.id = id
	e.contact_damage = hurts
	return e


func test_reach_is_the_drawn_foot() -> void:
	BotGuess.ON = true
	var e := _enemy(&"a", 0)
	var p: Player = auto_free(Player.new())
	var r := BotGuess.reach(e, p)
	SimWorld.body_shake = 25.0
	assert_float(BotGuess.reach(e, p)).is_equal(r)
	assert_float(r).is_equal_approx(e.body_radius + p.body_radius, 0.001)


## 관문이 흔든 것은 모두 돌아온다. 함께 쓰는 적 자료는 한 번만 뒤집는다.
func test_the_gate_shakes_and_returns() -> void:
	var one := _enemy(&"a", 20)
	var two: Enemy = auto_free(Enemy.new())
	two.data = one.data
	two.contact_damage = 0
	var stage: StageSim = StageSim.new(self)
	stage.spawner = auto_free(EnemySpawner.new())
	var a := EnemyArrow.new()
	stage.spawner.add_child(a)
	var was := [a.radius, a.player_radius, a.speed, a.direction]
	BotBlind._sizes(stage, [one, two])
	assert_bool(one.data.contact_only_attacking).is_true()
	assert_array([one.contact_damage, two.contact_damage]).is_equal([0, 10])
	assert_float(a.radius).is_not_equal(was[0])
	assert_vector(a.direction).is_not_equal(was[3])
	BotSwap.back_to(0)
	assert_bool(one.data.contact_only_attacking).is_false()
	assert_array([one.contact_damage, two.contact_damage]).is_equal([20, 0])
	assert_array([a.radius, a.player_radius, a.speed, a.direction]).is_equal(was)
	stage.spawner = null


func test_counts_real_hand_moves() -> void:
	BotLiftCount.reset()
	BotLiftCount.tap(1.0)  # 서서 친 톡
	BotLiftCount.tick(true, false)
	BotLiftCount.tap(1.0 + DT)  # 걷다가
	for k in 15:
		BotLiftCount.tick(false, true)
	BotLiftCount.tap(1.3)  # 걷고 싶어도 서 있었다
	BotLiftCount.tick(false, false)
	BotLiftCount.tap(3.0)  # 1초를 넘어 쌍이 아니다
	BotLiftCount.blocked(3.0)
	BotLiftCount.blocked(3.0)
	BotLiftCount.blocked(3.0 + DT)
	BotLiftCount.blocked(3.5)
	var d := BotLiftCount.report()
	assert_int(d["walk_lift"]).is_equal(1)
	assert_array([d["pair"], d["pair_walk"]]).is_equal([2, 1])
	assert_array([d["stand"], d["stand_max"]]).is_equal([1, 15])
	assert_array(d["stand_len"]).is_equal([0, 1, 0, 0, 0])
	assert_array([d["flick_no"], d["flick_no_t"]]).is_equal([2, 3])
