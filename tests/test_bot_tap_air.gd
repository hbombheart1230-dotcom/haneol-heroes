extends GdUnitTestSuite
## 봇 25의 '헛톡이면 걷는다' (BotTapAir): 멈춤이 톡 사이보다 긴 사람 (0·2·5번)이 굳지 않는다.

const STAGE := "res://data/stages/hansan_1592.tres"
const DT := 1.0 / 60.0
const LONG := [0, 2, 5]

var _sim: StageSim
var _keep: Array


func before_test() -> void:
	BossSim.reset_globals()
	_keep = [BotHands.P, BotHands.NAME, BotPeople.ON, BotPace.WALK_TAP, BotPace._pause, BotLift.ON, BotTapAir.ON, SimSkilled.on, SimSkilled.prob, SimSkilled.delay]
	_sim = StageSim.new(self)
	await _sim.setup_stage(ResourceLoader.load(STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)


func after_test() -> void:
	_sim.free_all()
	BotHands.P = _keep[0]
	BotHands.NAME = _keep[1]
	BotPeople.ON = _keep[2]
	BotPace.WALK_TAP = _keep[3]
	BotPace._pause = _keep[4]
	BotLift.ON = _keep[5]
	BotTapAir.ON = _keep[6]
	SimSkilled.on = _keep[7]
	SimSkilled.prob = _keep[8]
	SimSkilled.delay = _keep[9]
	SimSkilled.reset()
	BotTapAir.reset()
	BotLift.reset()
	BossSim.reset_globals()


func test_only_in_bot_25() -> void:
	assert_bool(BotTapAir.ON).is_false()
	assert_str(BotVersion.pick("", "HH_BOT_TAPAIR", true, true, true, true)).is_equal("")
	assert_str(BotVersion.pick("", "HH_BOT_TAPAIR", true, true, true, true, true)).is_equal("1")


func test_a_hit_is_what_the_screen_shows() -> void:
	assert_bool(BotTapAir.struck({1: 10}, {1: 9}, {1: true})).is_true()
	assert_bool(BotTapAir.struck({1: 10}, {}, {})).is_true()  # 쓰러졌다
	assert_bool(BotTapAir.struck({1: 10}, {}, {1: true})).is_false()  # 화면 밖으로 나갔을 뿐
	assert_bool(BotTapAir.struck({1: 10}, {1: 10, 2: 5}, {1: true, 2: true})).is_false()


func test_these_people_pause_longer_than_they_tap() -> void:
	for i: int in LONG:
		assert_float(BotPeople.pause_of(i)).is_greater(BotPersona.axis(i, "tap_gap"))


## 안 닿는 적: 걸어가서 친다. 끄면 (앞의 흠) 그 자리에 굳는다.
func test_walks_to_a_foe_out_of_reach_and_hits_it() -> void:
	for i: int in LONG:
		var off := _play(i, false, 100.0)
		assert_float(off["dist"]).override_failure_message("사람 %d, 끔: %s" % [i, off]).is_greater(140.0)
		var on := _play(i, true, 100.0)
		assert_float(on["dist"]).override_failure_message("사람 %d, 켬: %s" % [i, on]).is_less_equal(100.0)
		assert_int(on["hits"]).override_failure_message("사람 %d, 켬: %s" % [i, on]).is_greater(3)


## 닿는 적: 더 다가가고 싶어도 서서 이어 친다 (끈 것과 똑같다).
func test_stands_and_keeps_hitting_a_foe_in_reach() -> void:
	for i: int in LONG:
		var on := _play(i, true, 400.0)
		assert_dict(on).override_failure_message("사람 %d: %s" % [i, on]).is_equal(_play(i, false, 400.0))
		assert_int(on["hits"]).is_greater(20)
		assert_int(BotTapAir.c["walks"]).is_equal(0)


## 8초: 160px 떨어져 가만히 선 적에게 (서고 싶은 거리 90, 톡은 170부터). 톡은 can px 안에서만 맞는다.
func _play(i: int, on: bool, can: float) -> Dictionary:
	var foe: Enemy = _sim.spawner.spawn_at(preload("res://data/enemies/waegun_soldier.tres"), _sim.player.global_position + Vector2(160.0, 0.0))
	foe.set_physics_process(false)
	foe.health.max = 100000  # 먼저: current는 max에서 잘린다
	foe.health.current = 100000
	BotHands.NAME = "persona%d" % i
	BotHands.P = BotProfile.of("persona%d" % i)
	BotHands.P["charge"] = false
	BotHands.P["counter"] = 0.0
	BotHands.P["dash_atk"] = "off"
	BotPeople.ON = true
	BotPace.WALK_TAP = true
	BotPace._pause = -1.0
	BotLift.ON = true
	BotTapAir.ON = on
	BotHands._bound = 0
	var p := _sim.player
	var home := p.global_position
	var tap := [0.0]
	var hits := 0
	var taps := 0
	for k in 480:
		_sim._t += DT
		var was: float = tap[0]
		BotDecision.tick(_sim, [foe], "w1", tap, {"_tell": TellLog.new()})
		p.global_position += p.move_input * p.move_speed * DT
		if tap[0] > was:
			taps += 1
			if p.global_position.distance_to(foe.global_position) <= can:
				hits += 1
				foe.health.current -= 1
	var out := {"dist": p.global_position.distance_to(foe.global_position), "hits": hits, "taps": taps}
	p.global_position = home
	p.set_move_input(Vector2.ZERO)
	foe.free()
	return out
