extends GdUnitTestSuite
## BotFinger (12-26): 봇의 손짓이 그 판의 진짜 TouchController를 거쳐도 읽힌다. 네 영웅의 물결 앞 20초.

const DT := 1.0 / 60.0
const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]

var _keep: Dictionary
var _was: Array
var _skilled: Array
var _sim: StageSim


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_was = [BotLift.ON, BotLift.TAP, BotLift.REDASH, SimCharge.ENABLED]
	_skilled = [SimSkilled.on, SimSkilled.prob, SimSkilled.delay]
	BotHands.P = BotProfile.of("human")
	SimCharge.ENABLED = true
	BotLift.ON = true
	BotLift.TAP = true
	BotLift.REDASH = true
	BotFinger.ON = true


func after_test() -> void:
	if _sim:
		await get_tree().process_frame  # 예고 층이 다음 틀에 붙는다 (RangedTelegraphLayer) — 그 뒤에 치움
		_sim.free_all()
		_sim = null
	BotFinger.ON = false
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


## 영웅마다 하나씩 (시험 돌리는 도구가 test_parameters를 못 센다).
func test_yi_sun_sin_is_read() -> void:
	await _reads(STAGES[0])


func test_gwanggaeto_is_read() -> void:
	await _reads(STAGES[1])


func test_sejong_is_read() -> void:
	await _reads(STAGES[2])


func test_saimdang_is_read() -> void:
	await _reads(STAGES[3])


func _reads(id: String) -> void:
	await _open(id)
	_play(20.0)
	var d := BotFinger.report()
	var n: Dictionary = d["n"]
	assert_int(int(n.get("톡", 0))).override_failure_message(str(d)).is_greater(5)
	assert_int(int(n.get("걷기", 0))).override_failure_message(str(d)).is_greater(30)
	for k in ["내닫기: 안 읽힘", "내닫기: 모으는 중", "내닫기: 방향", "톡: 안 읽힘", "걷기: 방향", "걷기가 튕김으로 읽힘", "손을 안 거친 내닫기", "모으기: 안 받음"]:
		assert_int(int((d["bad"] as Dictionary).get(k, 0))).override_failure_message("%s %s" % [k, d]).is_equal(0)


## 모으다가 곧장 튕기면 게임은 안 내닫는다: 셈에 걸리고 내닫지도 않는다.
func test_flick_while_charging_is_refused() -> void:
	await _open(STAGES[0])
	BotLift.ON = false
	BotLift.begin(_sim)
	assert_bool(BotFinger.active()).is_true()
	assert_bool(BotFinger.hold()).is_true()
	for i in 60:
		_sim._t += DT
		_sim.caster.tick(DT, _sim._t)
	assert_bool(_sim.caster.is_gesture_charging()).is_true()
	BotFinger._drag(BotFinger._at + Vector2.RIGHT * 160.0)
	assert_bool(_sim.player.is_dashing()).is_false()


## 화면이 손을 다 지우면 (패 고르기·구역 넘기) 봇도 쥔 것을 잊는다.
func test_wiped_hand_is_noticed() -> void:
	await _open(STAGES[0])
	BotLift.begin(_sim)
	assert_bool(BotFinger.hold()).is_true()
	_sim.charge._hold_left = 1.0
	BotFinger._ctrl.cancel_all()
	_sim._t += DT
	BotLift.begin(_sim)
	assert_bool(_sim.charge.holding()).is_false()
	assert_int(int(BotFinger.c["bad"].get("쥔 모으기 없음", 0))).is_equal(1)


## 걷는 쪽을 매 틱 꺾어도 튕김으로 읽히지 않는다 (다시 댄 자리가 앞 손짓의 줄 위면 게임이 잇는다).
func test_turning_every_tick_is_not_a_flick() -> void:
	await _open(STAGES[0])
	for i in 240:
		_sim._t += DT
		BotLift.begin(_sim)
		_sim.player.set_move_input(Vector2.from_angle(float(i * i % 17) * 0.37))
		BotLift.finish(_sim, EnemyAttack.now_sec())
		_sim.caster.tick(DT, _sim._t)
	assert_dict(BotFinger.c["bad"]).override_failure_message(str(BotFinger.report())).is_empty()
	assert_bool(_sim.player.is_dashing()).is_false()


## 봇이 가려 보는 동안 튕겨도 게임은 진짜 값으로 셈하고 (내닫기가 시작되는 순간), 끝나면 다시 가린 값이다 (BotSwap.real).
func test_the_game_sees_true_values_through_the_finger() -> void:
	await _open(STAGES[0])
	BotLift.begin(_sim)
	var mark := Node2D.new()
	_sim.player.get_parent().add_child(auto_free(mark))
	mark.position = Vector2(10, 20)
	var seen: Array = []
	_sim.player.dash_started.connect(func(_d: Vector2) -> void: seen.append(mark.position), CONNECT_ONE_SHOT)
	var n := BotSwap.mark()
	BotSwap.put(mark, &"position", Vector2(500, 500))
	assert_bool(BotFinger.flick(Vector2.RIGHT)).is_true()
	assert_array(seen).is_equal([Vector2(10, 20)])
	assert_vector(mark.position).is_equal(Vector2(500, 500))
	BotSwap.back_to(n)
	assert_vector(mark.position).is_equal(Vector2(10, 20))


## 끄면 손 받는 곳을 건드리지 않는다.
func test_off_leaves_the_controller_alone() -> void:
	BotFinger.ON = false
	await _open(STAGES[0])
	_play(3.0)
	assert_bool(BotFinger.active()).is_false()
	assert_bool((_sim.player.get_parent().get_node("TouchController") as TouchController).touch_input.is_active()).is_false()


func _open(id: String) -> void:
	_sim = StageSim.new(self)
	await _sim.setup_stage(ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)
	BotHands._bound = 0
	var tc := TouchController.new()
	tc.name = "TouchController"
	tc.player = _sim.player
	tc.skill_caster = _sim.caster
	tc.process_mode = Node.PROCESS_MODE_DISABLED
	_sim.player.get_parent().add_child(auto_free(tc))
	_sim._t = 1.0


func _play(limit: float) -> void:
	var res := {"by": {}, "damage": 0, "hz_strikes": 0, "hz_enemy_hits": 0, "hz_hero_hits": 0, "hz_taken": 0, "hz_ticks": 0, "lane_taken": 0}
	var tap := [0.0]
	var r := {"_tell": TellLog.new()}
	while _sim._t < limit and not _sim.player.is_dead():
		_sim._t += DT
		Engine.time_scale = 1.0
		for c in _sim.spawner.get_children():
			c.set_physics_process(false)
		var list := _sim.enemies()
		BotDecision.tick(_sim, list, "w1", tap, r)
		_sim.dash_frame = _sim.player.is_dashing()
		_sim.player._physics_process(DT)
		_sim.caster.tick(DT, _sim._t)
		_sim.atk.tick(DT, list)
		_sim._tick_shots(list)
		_sim._tick_world(list, res)
		_sim._tick_hazards(res)
		_sim.spawner.tick(DT)
		SimWorld.flush(_sim)
