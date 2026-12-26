extends GdUnitTestSuite
## 합격 시험 (12-26 astra 검토): 봇의 손짓을 진짜 TouchController로 되풀이하면 같은 행동이 나온다. 앞 봇의 '모으는 중 내닫기'는 여기서 걸린다.

const RIG := preload("res://tests/charge_cancel_rig.gd")
const STAGE := "res://data/stages/hansan_1592.tres"
const DT := 1.0 / 60.0

var _keep: Dictionary
var _was: Array
var _skilled: Array


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_was = [BotLift.ON, BotLift.TAP, BotLift.REDASH, SimCharge.ENABLED]
	_skilled = [SimSkilled.on, SimSkilled.prob, SimSkilled.delay]
	BotHands.P = BotProfile.of("human")
	SimCharge.ENABLED = true


func after_test() -> void:
	BotLift.tape = null
	BotLift.ON = _was[0]
	BotLift.TAP = _was[1]
	BotLift.REDASH = _was[2]
	SimCharge.ENABLED = _was[3]
	SimSkilled.on = _skilled[0]
	SimSkilled.prob = _skilled[1]
	SimSkilled.delay = _skilled[2]
	SimSkilled.reset()
	BotHands.P = _keep
	BotLift.reset()
	BossSim.reset_globals()


func test_fight_replays_the_same_through_the_real_controller() -> void:
	BotLift.ON = true
	BotLift.TAP = true
	BotLift.REDASH = true
	var tape := await _fight(30.0)
	var rep := _replay(tape)
	assert_array(rep.bad.slice(0, 20)).override_failure_message("어긋난 손짓 %d: %s" % [rep.bad.size(), rep.bad.slice(0, 6)] + _near(tape, rep.bad)).is_empty()
	assert_int(int(rep.seen["dash"])).is_greater(3)
	assert_int(int(rep.seen["tap"])).is_greater(10)
	assert_int(int(rep.seen["charge"])).is_greater(0)
	assert_int(int(rep.seen["walk"])).is_greater(60)


## 되풀이가 정말 가려내나: 모으다가 곧장 내닫는 손짓은 게임에서 안 나간다.
func test_dash_out_of_a_charge_is_caught() -> void:
	var tape: Array = []
	for i in 60:
		tape.append({"t": 1.0 + i * DT, "move": Vector2.ZERO, "acts": [], "hold": true, "was": false})
	var rep := _replay(tape)
	var at := -1
	for i in 60:  # 언제 모으기가 시작됐나 (영웅 값에 기대지 않게 되풀이가 말한 첫 어긋남에서)
		if rep.bad.size() > 0 and at < 0 and (rep.bad[0] as String).begins_with("%.2f" % float(tape[i]["t"])):
			at = i
	assert_int(at).is_greater(5)
	for i in range(at, 60):
		tape[i]["was"] = true
	tape.append({"t": 2.0 + DT, "move": Vector2.ZERO, "acts": [["dash", Vector2.RIGHT]], "hold": false, "was": true})
	var bad := _replay(tape).bad
	assert_int(bad.size()).is_equal(1)
	assert_str(bad[0]).contains("봇만 나갔다")


## 첫 어긋남 앞 1.5초에 봇이 한 손짓.
func _near(tape: Array, bad: Array) -> String:
	if bad.is_empty():
		return ""
	var at := float((bad[0] as String).get_slice(" ", 0))
	var out := ""
	var was := false
	for x: Dictionary in tape:
		if float(x["t"]) > at - 1.5 and float(x["t"]) < at + 0.1 and (not (x["acts"] as Array).is_empty() or bool(x["hold"]) != was):
			out += " | %.2f %s 누름 %s 모음 %s" % [x["t"], x["acts"], x["hold"], x["was"]]
		was = x["hold"]
	return out


func _replay(tape: Array) -> BotTouchReplay:
	var rig: Node = auto_free(RIG.new())
	add_child(rig)
	rig.setup("yi_sun_sin")
	var rep := BotTouchReplay.new(rig)
	rep.run(tape)
	return rep


## 봇 한 판의 앞 몇 초 (StageSim.run_waves와 같은 차례, 마지막 입력만 BotDecision).
func _fight(limit: float) -> Array:
	var sim := StageSim.new(self)
	await sim.setup_stage(ResourceLoader.load(STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)
	BotHands._bound = 0
	BotLift.tape = []
	var res := {"by": {}, "damage": 0, "hz_strikes": 0, "hz_enemy_hits": 0, "hz_hero_hits": 0, "hz_taken": 0, "hz_ticks": 0, "lane_taken": 0}
	var tap := [0.0]
	var r := {"_tell": TellLog.new()}
	while sim._t < limit and not sim.player.is_dead():
		sim._t += DT
		Engine.time_scale = 1.0
		for c in sim.spawner.get_children():
			c.set_physics_process(false)
		var list := sim.enemies()
		BotDecision.tick(sim, list, "w1", tap, r)
		sim.dash_frame = sim.player.is_dashing()
		sim.player._physics_process(DT)
		sim.caster.tick(DT, sim._t)
		sim.atk.tick(DT, list)
		sim._tick_shots(list)
		sim._tick_world(list, res)
		sim._tick_hazards(res)
		sim.spawner.tick(DT)
		SimWorld.flush(sim)
	var tape: Array = BotLift.tape
	BotLift.tape = null
	sim.free_all()
	return tape
