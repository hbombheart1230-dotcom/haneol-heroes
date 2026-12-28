extends GdUnitTestSuite
## 줄이 친 뒤 남은 띠를 보고 비킨다 (BotLateBand, 12-28). 봇 한 틱(BotDecision.tick)을 통째로 돌린다. 기본은 꺼짐.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")
const STAGE := "res://data/stages/hansan_1592.tres"
const DT := 1.0 / 60.0
const REACT := 0.25
const WAIT := 0.6  ## 줄이 친 뒤 띠가 남는 초 (오시와케 어려움)

var _keep: Dictionary
var _skilled: Array
var _sim: StageSim


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_skilled = [SimSkilled.on, SimSkilled.prob, SimSkilled.delay]
	BotHands.P = BotProfile.of("human")
	BotHands.P["react"] = [REACT, REACT]
	BotHands.P["miss"] = 0.0
	BotHands.P["crowd"] = 0.0
	BotHands.P["walk_err"] = 0.0
	BotHands.P["walk_p"] = 1.0
	BotHands.P["wait_out"] = true
	BotHands.P["panic"] = 0.0
	BotHands.P["offscreen"] = true
	BotHands.P["dash_atk"] = "off"
	BotHands.P["charge"] = false
	BotHands.P["counter"] = 0.0
	_sim = StageSim.new(self)
	await _sim.setup_stage(ResourceLoader.load(STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)


func after_test() -> void:
	BotLateBand.ON = false
	BotLateBand.reset()
	_sim.free_all()
	SimSkilled.on = _skilled[0]
	SimSkilled.prob = _skilled[1]
	SimSkilled.delay = _skilled[2]
	SimSkilled.reset()
	BotHands.P = _keep
	BossSim.reset_globals()


func test_off_unless_asked() -> void:
	assert_bool(BotLateBand.ON).is_false()
	assert_that(PairRun.ARMS["lateband"]).is_equal({"ver": "v25", "HH_BOT_LATEBAND": "1"})
	var r := _play(false)
	assert_int(r["seen_dash"]).is_equal(0)
	assert_dict(BotLateBand.c).is_equal({"in": 0, "late": 0, "walk": 0, "dash": 0, "out": 0, "wait": 0})


## 걷는 사람: 띠에 든 뒤 제 반응이 지나야 걷기 시작하고, 터지기 전에 나와 밖에서 기다린다.
func test_walks_out_only_after_its_own_reaction() -> void:
	var r := _play(true)
	assert_int(BotLateBand.c["in"]).override_failure_message(str(r, BotLateBand.c)).is_equal(1)
	assert_int(BotLateBand.c["walk"]).is_equal(1)
	assert_float(r["acted"]).is_between(REACT - 0.001, REACT + DT * 2.0)
	assert_bool(r["inside"]).is_false()
	assert_int(BotLateBand.c["out"]).is_equal(1)
	assert_int(BotLateBand.c["wait"]).is_greater(0)


## 안 걷는 사람은 끝 무렵에 튕긴다.
func test_the_one_who_does_not_walk_dashes() -> void:
	BotHands.P["walk_p"] = 0.0
	var r := _play(true)
	assert_int(BotLateBand.c["dash"]).override_failure_message(str(r, BotLateBand.c)).is_equal(1)
	assert_int(BotLateBand.c["walk"]).is_equal(0)
	assert_float(r["acted"]).is_greater_equal(REACT - 0.001)


## 그 예고를 놓친 사람은 남은 띠도 모른다: 비키지도 밖에서 기다리지도 않고 하던 대로 대장에게 걷는다.
func test_a_missed_tell_leaves_the_band_unseen() -> void:
	BotHands.P["miss"] = 1.0
	var r := _play(true)
	assert_float(r["acted"]).is_equal(-1.0)
	assert_int(int(BotLateBand.c["walk"]) + int(BotLateBand.c["dash"]) + int(BotLateBand.c["wait"])).override_failure_message(str(r, BotLateBand.c)).is_equal(0)


## 띠가 반응보다 먼저 터지면 (옛 0.15초) 아무것도 못 한다.
func test_the_old_short_gap_is_still_too_short() -> void:
	var r := _play(true, 0.15)
	assert_float(r["acted"]).is_equal(-1.0)
	assert_int(BotLateBand.c["late"]).override_failure_message(str(r, BotLateBand.c)).is_equal(1)


## 줄 예고 0.5초를 밖에서 본 뒤, 줄이 치는 틀에 띠 가장자리 40px 안에 내려앉는다.
func _play(on: bool, wait := WAIT) -> Dictionary:
	BotLateBand.ON = on
	BotHands._bound = 0
	var p := _sim.player
	var foe: Enemy = _sim.spawner.spawn_at(load("res://data/enemies/waegun_commander.tres"), p.global_position + Vector2(0.0, -250.0))
	foe.set_physics_process(false)
	foe.target = p
	var lane := EnemyAttackData.new()
	lane.kind = EnemyAttackData.Kind.THRUST
	lane.windup = 0.5
	lane.length = 420.0
	lane.width = 90.0
	lane.trigger_range = 9999.0
	lane.damage = 5
	foe.attack.data = lane
	assert_bool(foe.attack.begin_windup(foe.global_position, p)).is_true()
	var marks := BossMark.spawn(foe)
	assert_int(marks.size()).is_equal(2)
	for m in marks:
		m.set_physics_process(false)
	var home := p.global_position
	p.global_position = foe.global_position - foe.attack.aim_dir * 300.0  # 대장 뒤: 줄도 띠도 아닌 곳
	var tap := [99.0]
	for k in 24:
		_step(foe, tap)
	foe.attack.state = EnemyAttack.State.RECOVER
	var band: BossMark = marks[0]
	var side := (band.global_position - home).project(band.dir.orthogonal()).normalized()
	p.global_position = band.global_position + side * (band.data.band_width * 0.5 - 40.0)
	p.set_move_input(Vector2.ZERO)
	assert_bool(band.contains(p.global_position)).is_true()
	for m in marks:
		m._fire_left = wait
	var acted := -1.0
	var dashes := 0
	var t := 0.0
	while t < wait - 0.001:
		_step(foe, tap)
		if acted < 0.0 and on and (int(BotLateBand.c["walk"]) + int(BotLateBand.c["dash"])) > 0:
			acted = t
		dashes += 1 if p.is_dashing() else 0
		p.global_position += p.move_input * p.move_speed * DT
		t += DT
		for m in marks:
			m._fire_left = maxf(wait - t, 0.001)
	var out := {"acted": acted, "inside": band.contains(p.global_position), "seen_dash": dashes}
	for m in marks:
		m.struck = true
	_step(foe, tap)
	return out


func _step(foe: Enemy, tap: Array) -> void:
	_sim._t += DT
	BotDecision.tick(_sim, [foe], "boss", tap, {"_tell": TellLog.new()})
