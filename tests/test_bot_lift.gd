extends GdUnitTestSuite
## 봇 23 손 (12-26, BotLift): 모으던 손을 떼야 튕긴다 · 톡이 모으기 시작을 늦춘다 · 못 나간 내닫기를 다시.

const YI := "res://data/heroes/yi_sun_sin.tres"

var _sim: BossSim
var _was: Array


func before_test() -> void:
	_was = [BotLift.ON, BotLift.TAP, BotLift.REDASH, SimCharge.ENABLED]
	SimCharge.ENABLED = true
	_sim = BossSim.new(self)
	_sim.use_hero(YI, 90.0, 170.0)
	await _sim.setup(ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, 11)
	_sim.player.global_position = _sim.boss.global_position + Vector2(0, 80)
	_sim.aim = _sim.boss
	BotLift.reset()


func after_test() -> void:
	BotLift.ON = _was[0]
	BotLift.TAP = _was[1]
	BotLift.REDASH = _was[2]
	SimCharge.ENABLED = _was[3]
	BotLift.reset()
	_sim.free_all()


func test_off_unless_asked() -> void:
	assert_array([BotLift.ON, BotLift.TAP, BotLift.REDASH]).is_equal([false, false, false])


func test_off_dashes_out_of_a_charge_and_counts_it() -> void:
	BotLift.ON = false
	_charge()
	_sim.player.dash_started.connect(func(_d: Vector2) -> void: BotLift.on_dash(_sim.caster, {}, _sim.player.global_position))
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_true()
	assert_int(int(BotLift.c["all"])).is_equal(1)


## 켜면: 그 틱에는 손만 뗀다 → GAP 동안 걷기·내닫기 없음 → 그 뒤 튕긴다.
func test_on_lifts_first_then_flicks() -> void:
	BotLift.ON = true
	_charge()
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_false()
	assert_bool(_sim.charge.holding()).is_false()
	assert_bool(_sim.caster.is_gesture_charging()).is_false()
	_sim.player.set_move_input(Vector2.RIGHT)
	BotLift.finish(_sim, EnemyAttack.now_sec())
	assert_vector(_sim.player.move_input).is_equal(Vector2.ZERO)
	_step(BotLift.GAP - 0.03)
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_false()
	_step(0.05)
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_true()
	assert_int(int(BotLift.c["lift"])).is_equal(1)


## 누르기만 했으면 (모으기 전) 게임에서도 튕겨진다.
func test_pressed_finger_may_flick() -> void:
	BotLift.ON = true
	BotLift.begin(_sim)
	assert_bool(_sim.charge.tick(_sim, [_sim.boss], false, 1.0 / 60.0, false)).is_true()
	assert_bool(_sim.caster.is_gesture_charging()).is_false()
	assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_true()
	assert_bool(_sim.charge.holding()).is_false()  # 튕긴 손가락은 더는 누름이 아니다


## 튕긴 손가락은 GAP 뒤에야 또 튕긴다 (끄면 앞 봇 그대로).
func test_two_flicks_need_the_gap() -> void:
	for on: bool in [false, true]:
		BotLift.ON = on
		BotLift.reset()
		BotLift.begin(_sim)
		_sim.player.dash.charges = _sim.player.dash.max_charges
		assert_bool(BotLift.dash(_sim.player, Vector2.RIGHT)).is_true()
		_sim.player._dash_time_left = 0.0
		assert_bool(BotLift._just_flicked()).is_equal(on)
		_step(1.0 / 60.0)
		if on:
			assert_bool(BotLift.dash(_sim.player, Vector2.LEFT)).is_false()
		_step(BotLift.GAP)
		assert_bool(BotLift._just_flicked()).is_false()
		assert_bool(BotLift.dash(_sim.player, Vector2.LEFT)).is_true()


## 반격: 모으던 손이면 먼저 떼고 나중에, 막 누른 손이면 그 손을 떼는 것이 반격이다.
func test_counter_needs_the_finger_too() -> void:
	BotLift.ON = true
	_charge()
	assert_bool(BotLift.may_tap()).is_false()
	assert_bool(_sim.charge.holding()).is_false()
	_step(BotLift.GAP + 0.02)
	assert_bool(BotLift.may_tap()).is_true()


func test_pressed_finger_counters_by_lifting() -> void:
	BotLift.ON = true
	BotLift.begin(_sim)
	assert_bool(_sim.charge.tick(_sim, [_sim.boss], false, 1.0 / 60.0, false)).is_true()
	assert_bool(BotLift.may_tap()).is_true()
	assert_bool(_sim.charge.holding()).is_false()


## 제때 뗀 모으기도 손가락은 뜬다.
func test_any_release_lifts_the_finger() -> void:
	BotLift.ON = true
	_charge()
	_sim.charge.release(_sim)
	assert_bool(BotLift.away(EnemyAttack.now_sec())).is_false()
	BotLift.let_go(_sim, EnemyAttack.now_sec())
	assert_bool(BotLift.away(EnemyAttack.now_sec())).is_true()


func test_tap_delays_the_next_charge_like_the_game() -> void:
	for on: bool in [false, true]:
		BotLift.TAP = on
		_sim.caster.gesture.last_tap = -INF
		BotLift.begin(_sim)
		BotLift.tapped(_sim.caster)
		var k := _sim.caster.kit
		assert_float(_sim.caster.gesture.threshold(_sim.caster, _sim._t + 0.1)).is_equal_approx(
			maxf(k.gesture_mash_hold_threshold if on else k.gesture_hold_threshold, InputSensitivity.hold_floor()), 0.001)


func test_redash_waits_for_a_charge_and_the_gap() -> void:
	var p := _sim.player
	var inf := {"no_dash": true, "nd_at": 1.0}
	BotLift.REDASH = false
	assert_bool(BotLift.again(inf, p, 2.0)).is_false()
	BotLift.REDASH = true
	p.dash.charges = 0
	assert_bool(BotLift.again(inf, p, 2.0)).is_false()
	p.dash.charges = 1
	assert_bool(BotLift.again(inf, p, 1.1)).is_false()
	assert_bool(BotLift.again(inf, p, 1.2)).is_true()


func _step(s: float) -> void:
	_sim._t += s


func _charge() -> void:
	BotLift.begin(_sim)
	assert_bool(_sim.charge.tick(_sim, [_sim.boss], false, 1.0 / 60.0, false)).is_true()
	for i in 45:
		_step(1.0 / 60.0)
		_sim.charge.tick(_sim, [_sim.boss], false, 1.0 / 60.0, false)
	assert_bool(_sim.caster.is_gesture_charging()).is_true()
	BotLift.begin(_sim)


## 봇 23 = 봇 22.1의 것 + 바로잡기 여덟. 적은 값이 먼저.
func test_bot_23_turns_on_the_nine() -> void:
	assert_str(BotHands.base_of("v23persona7")).is_equal("persona7")
	for k: String in ["HH_BOT_LIFT", "HH_BOT_TAP", "HH_BOT_REDASH", "HH_BOT_HIDDEN", "HH_BOT_TRACK", "HH_BOT_HEAR", "HH_BOT_RESEE", "HH_BOT_WALKHAND", "HH_BOT_FINGER"]:
		assert_str(BotVersion.pick("", k, true, true, true)).is_equal("1")
		assert_str(BotVersion.pick("", k, true, true)).is_equal("")
		assert_str(BotVersion.pick("0", k, true, true, true)).is_equal("0")
	assert_str(BotVersion.pick("", "HH_BOT_SHOWN", true, true, true)).is_equal("1")
	assert_str(BotVersion.pick("", "HH_BOT_ARROW", true, true, true)).is_equal("1")
