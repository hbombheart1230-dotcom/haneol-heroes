extends GdUnitTestSuite
## 봇 24: 사람보다 빠르던 손 둘을 잰 값으로 (BotPace).

const DT := 1.0 / 60.0
var _sim: BossSim
var _keep: Array


func before_test() -> void:
	_keep = [BotLift.ON, BotPace.FLICK, BotPace.WALK_TAP, BotPace._gap, BotTapSense.ON]
	_sim = BossSim.new(self)
	_sim.use_hero("res://data/heroes/yi_sun_sin.tres", 90.0, 170.0)
	await _sim.setup(ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, 11)
	BotLift.reset()
	BotLift.ON = true
	BotLift.begin(_sim)


func after_test() -> void:
	BotLift.ON = _keep[0]
	BotPace.FLICK = _keep[1]
	BotPace.WALK_TAP = _keep[2]
	BotPace._gap = _keep[3]
	BotTapSense.ON = _keep[4]
	BotTapSense.reset()
	BotLift.reset()
	_sim.free_all()


func test_off_unless_asked() -> void:
	assert_array([BotPace.FLICK, BotPace.WALK_TAP]).is_equal([false, false])
	assert_float(BotPace.flick_gap(0.15)).is_equal(0.15)


## 사람들의 튕김 사이가 잰 분포 (평균 0.29, 표준편차 0.08) 안이고, 잘하는 끝이 서툰 끝보다 빠르다.
func test_people_follow_the_measured_spread() -> void:
	var sum := 0.0
	for i in 20:
		var gap := BotPace.gap_of(i)
		sum += gap
		assert_float(gap).is_between(0.1299, 0.4501)  # 잰 분포의 두 표준편차 안
		assert_float(BotPace.gap_of(i)).is_equal(gap)
	assert_float(sum / 20.0).is_between(0.25, 0.33)
	assert_float(BotPace.gap_of(-1)).is_equal_approx(0.29, 0.0001)
	assert_float(BotPace.gap_of(20)).is_less(BotPace.gap_of(24))
	assert_float(BotPace.gap_of(24)).is_less(BotPace.gap_of(21))


func test_second_flick_waits_the_measured_gap() -> void:
	BotPace.FLICK = true
	BotPace._gap = 0.29
	_sim.player.dash.charges = _sim.player.dash.max_charges
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_true()
	_sim.player._dash_time_left = 0.0
	_sim._t += 0.2
	assert_bool(BotLift.dash(_sim.player, Vector2.LEFT)).is_false()
	var inf := {"nd_at": EnemyAttack.now_sec()}  # 막힌 부름은 튕긴 것이 아니다: 간격이 두 겹이 되지 않는다
	var redash := BotLift.REDASH
	BotLift.REDASH = true
	assert_bool(BotLift.again(inf, _sim.player, EnemyAttack.now_sec())).is_false()
	_sim._t += 0.1
	assert_bool(BotLift.again(inf, _sim.player, EnemyAttack.now_sec())).is_true()
	BotLift.REDASH = redash
	assert_bool(BotLift.dash(_sim.player, Vector2.LEFT)).is_true()


## 걷다가 톡: 한 바퀴 동안 못 걷고 못 튕긴다. 서서 톡: 그대로.
func test_tap_while_walking_stops_the_walk() -> void:
	for on: bool in [false, true]:
		for move: Vector2 in [Vector2.ZERO, Vector2.RIGHT]:
			BotPace.WALK_TAP = on
			BotLift.reset()
			BotLift.begin(_sim)
			_sim.player.set_move_input(move)
			BotLift.tapped(_sim.caster)
			BotLift.finish(_sim, EnemyAttack.now_sec())
			var stopped := on and move != Vector2.ZERO
			assert_vector(_sim.player.move_input).is_equal(Vector2.ZERO if stopped else move)
			assert_bool(BotLift.wait()).is_equal(stopped)
			assert_int(int(BotLift.c["still"])).is_equal(1 if stopped else 0)
			_sim._t += BotPace.CYCLE + DT
			assert_bool(BotLift.away(EnemyAttack.now_sec())).is_false()


## 톡 뒤 멈춤의 앞 30%가 지나면 튕길 수 있다. 걷기는 끝까지 못 한다.
func test_flick_only_waits_for_the_finger_to_land_again() -> void:
	var keep := BotPace.TAP_FLICK
	BotPace.WALK_TAP = true
	for on: bool in [false, true]:
		BotPace.TAP_FLICK = on
		BotLift.reset()
		BotLift.begin(_sim)
		_sim.player.set_move_input(Vector2.RIGHT)
		BotLift.tapped(_sim.caster)
		assert_bool(BotLift.wait()).is_true()
		_sim._t += BotPace.CYCLE * 0.5
		assert_bool(BotLift.wait()).is_equal(not on)
		assert_bool(BotLift.away(EnemyAttack.now_sec())).is_true()
		assert_bool(BotLift.wait(false)).is_true()
		_sim._t += BotPace.CYCLE
	BotPace.TAP_FLICK = keep


func test_bot_24_is_bot_23_and_two_more() -> void:
	assert_str(BotHands.base_of("v24persona7")).is_equal("persona7")
	for k: String in ["HH_BOT_FLICKGAP", "HH_BOT_WALKTAP"]:
		assert_str(BotVersion.pick("", k, true, true, true, true)).is_equal("1")
		assert_str(BotVersion.pick("", k, true, true, true)).is_equal("")
		assert_str(BotVersion.pick("0", k, true, true, true, true)).is_equal("0")
	assert_str(BotVersion.pick("", "HH_BOT_FINGER", true, true, true, true)).is_equal("1")


## 봇 24b: 멈춘 사이 닿을 것이면 걷고, 아니면 친다.
func test_the_three_dangers() -> void:
	assert_bool(BotTapSense.touches(80.0, 100.0, 0.176, 46.0)).is_false()  # 17.6px 다가와도 62px
	assert_bool(BotTapSense.touches(80.0, 250.0, 0.176, 46.0)).is_true()
	assert_bool(BotTapSense.touches(40.0, -50.0, 0.176, 46.0)).is_true()  # 이미 닿아 있다
	assert_bool(BotTapSense.touches(60.0, -300.0, 0.176, 46.0)).is_false()  # 물러가는 적
	assert_float(BotTapSense.closing(Vector2(100, 0), Vector2(90, 0), Vector2.ZERO, 0.1)).is_equal_approx(100.0, 0.001)
	assert_bool(BotTapSense.too_late(0.45, 0.32)).is_true()  # 치고 나면 0.27초: 튕길 때를 놓친다
	assert_bool(BotTapSense.too_late(0.60, 0.32)).is_false()


func test_walks_first_only_when_a_foe_would_arrive() -> void:
	var stage := StageSim.new(self)
	stage.player = _sim.player
	stage.spawner = _sim.spawner
	var foe := _sim.boss
	foe.contact_damage = 10
	foe.data.contact_only_attacking = false
	var me := _sim.player.global_position
	for on: bool in [false, true]:
		BotTapSense.ON = on
		for step: float in [2.0, 0.1]:  # 한 틱에 다가온 px: 초당 120 · 6
			BotTapSense.reset()
			var reach := BossSim.SENSOR + SimWorld.body_r(foe)
			foe.global_position = me + Vector2(reach + 10.0 + step, 0)
			BotTapSense.watch(stage, [foe], 1.0)
			foe.global_position = me + Vector2(reach + 10.0, 0)
			BotTapSense.watch(stage, [foe], 1.0 + DT)
			_sim.player.set_move_input(Vector2.RIGHT)
			assert_bool(BotTapSense.walk_first(stage, [foe], [], [], 1.0 + DT)).is_equal(on and step > 1.0)
			_sim.player.set_move_input(Vector2.ZERO)
			assert_bool(BotTapSense.walk_first(stage, [foe], [], [], 1.0 + DT)).is_false()  # 서서 치는 톡은 값이 없다
	stage.player = null
	stage.spawner = null


## 멈춘 창에서 맞은 수와 틱.
func test_counts_the_hits_taken_while_stopped() -> void:
	BotPace.WALK_TAP = true
	_sim.player.set_move_input(Vector2.RIGHT)
	BotLift.tapped(_sim.caster)
	BotLift.finish(_sim, EnemyAttack.now_sec())
	BotLift.on_hurt()
	_sim._t += BotPace.CYCLE + DT
	BotLift.finish(_sim, EnemyAttack.now_sec())
	BotLift.on_hurt()
	assert_array([BotLift.c["n"], BotLift.c["tap_n"], BotLift.c["tap_still"], BotLift.c["hits"], BotLift.c["tap_hits"]]).is_equal([2, 1, 1, 2, 1])
