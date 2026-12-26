extends GdUnitTestSuite
## 봇 23 눈 (BotSight): 보이는 것은 같고 숨은 값만 다른 두 판에서 드러나기 전까지 결정이 같다. 끄면 앞 봇 그대로 (숨은 값에 갈린다).

const STAGE := "res://data/stages/hansan_1592.tres"
const ME := Vector2(100, 0)

var _p: Dictionary
var _was: Array


func before_test() -> void:
	_p = BotHands.P
	_was = [BotSight.HIDE, BotSight.TRACK]
	BotHands.P = BotProfile.of("human").duplicate()
	BotHands.P["pose_learn"] = 0.1
	BotHands.P["pose_react"] = 0.3
	BotSight.HIDE = false
	BotSight.TRACK = false
	BotSight.reset()
	BotPose.reset()


func after_test() -> void:
	BotSight.reset()
	BotSight.HIDE = _was[0]
	BotSight.TRACK = _was[1]
	BotHands.P = _p
	BotPose.reset()


func _attack(kind: EnemyAttackData.Kind, level: int, left: float, target := ME) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.windup = 0.9
	d.radius = 120.0
	d.length = 380.0
	d.width = 90.0
	var a := EnemyAttack.new(d)
	a.tell_level = level
	a.state = EnemyAttack.State.WINDUP
	a._timer = left
	a.target_point = target
	return a


func _inf(a: EnemyAttack, late := 0.0, n := 0) -> Dictionary:
	return {"a": a, "e": null, "serial": [7, n], "name": "t", "delay": 0.3, "edge": 1.0, "plan": "", "me": ME, "body": Vector2.ZERO,
		"pose": {"m": 0.0, "turn": 0.3, "far": 1.0, "late": late}}


func _same(x: Array, y: Array) -> bool:
	return str(x) == str(y)


## 넓이 판단을 격자로: 어디가 맞을 자리로 보이나.
func _map(inf: Dictionary) -> Array:
	var out := []
	for x in range(-200, 400, 40):
		for y in range(-200, 240, 40):
			out.append(BotSight.inside(inf, Vector2(x, y), 5.0))
	return out


func test_hidden_landing_spot_does_not_leak_until_the_floor_shows() -> void:
	var one := _inf(_attack(EnemyAttackData.Kind.SLAM, 2, 0.5, ME))
	var two := _inf(_attack(EnemyAttackData.Kind.SLAM, 2, 0.5, ME + Vector2(80, 0)))
	assert_bool(BotPose.guessing(one, 5.0)).is_true()
	assert_bool(_same(_map(one), _map(two))).is_false()  # 앞 봇: 샌다
	BotSight.HIDE = true
	assert_bool(_same(_map(one), _map(two))).is_true()
	(two["a"] as EnemyAttack).tell_level = 0  # 바닥이 보이면 진짜 자리
	(one["a"] as EnemyAttack).tell_level = 0
	assert_bool(_same(_map(one), _map(two))).is_false()


func test_falling_weight_and_leap_shadow_show_the_spot() -> void:
	var a := _attack(EnemyAttackData.Kind.SLAM, 2, 0.5)
	assert_bool(BotSight.blind_slam(a)).is_true()
	a.data.leap = true
	assert_bool(BotSight.blind_slam(a)).is_false()
	a.data.leap = false
	a.data.drop_weight = SlamWeightData.new()
	assert_bool(BotSight.blind_slam(a)).is_false()
	assert_bool(BotSight.blind_slam(_attack(EnemyAttackData.Kind.CONE, 2, 0.5))).is_false()


func test_guess_follows_the_attacks_habit() -> void:
	var d := EnemyAttackData.new()
	assert_vector(BotSight.guess_center(d, Vector2.ZERO, ME)).is_equal(ME)
	d.aim_frac = 0.5
	assert_vector(BotSight.guess_center(d, Vector2.ZERO, ME)).is_equal(ME * 0.5)
	d.strike_at_self = true
	assert_vector(BotSight.guess_center(d, Vector2.ZERO, ME)).is_equal(Vector2.ZERO)


func test_order_follows_the_felt_time_not_the_true_time() -> void:
	for world: Array in [[0.5, 0.1], [0.7, -0.1]]:  # 진짜 남은 시간은 다르고 느낀 것은 같다 (0.6)
		var x := _inf(_attack(EnemyAttackData.Kind.CONE, 2, world[0]), world[1], 1)
		var y := _inf(_attack(EnemyAttackData.Kind.CONE, 2, 0.55), 0.0, 2)
		var out := [x, y]
		BotSight.sort(out, 5.0)
		assert_bool(is_same(out[0], y)).is_true()


## 겨눔이 도는 예고: now 5.0부터 틱마다 담고, turn_at에 90도 돈다. 반환 = 틱마다 아는 방향.
func _aims(turn: bool, eye_until := INF) -> Array:
	var a := _attack(EnemyAttackData.Kind.CHARGE, 0, 9.0)
	a.aim_dir = Vector2.RIGHT
	var inf := _inf(a)
	var out := []
	for i in 60:
		var now := 5.0 + i / 60.0
		if turn and i == 20:
			a.aim_dir = Vector2.DOWN
		BotSight.keep(inf, a, now < eye_until, now)
		out.append(BotSight.view(inf, now)[1])
	return out


func test_aim_change_reaches_the_hand_after_one_human_lag() -> void:
	assert_int(_aims(true).find(Vector2.DOWN)).is_equal(20)  # 앞 봇: 바로
	BotSight.TRACK = true
	var first := _aims(true).find(Vector2.DOWN)
	assert_int(first).is_between(26, 32)  # 0.1~0.2초
	assert_bool(_same(_aims(true).slice(0, first), _aims(false).slice(0, first))).is_true()  # 드러나기 전까지 같다
	assert_bool(_same(_aims(false), _aims(false).map(func(_v: Vector2) -> Vector2: return Vector2.RIGHT))).is_true()  # 안 움직이는 겨눔은 안 늦는다


func test_aim_change_off_screen_is_not_known() -> void:
	BotSight.TRACK = true
	assert_int(_aims(true, 5.0 + 15 / 60.0).find(Vector2.DOWN)).is_equal(-1)


func test_lag_stays_in_the_human_range() -> void:
	assert_float(BotSight.lag_of([0.0, 0.0], 0.3)).is_equal_approx(0.1, 0.001)
	assert_float(BotSight.lag_of([0.9, 1.0], 0.3)).is_equal_approx(0.2, 0.001)
	assert_float(BotSight.lag_of([0.0, 0.0], 0.0)).is_equal(0.0)


func test_true_values_come_back() -> void:
	BotSight.HIDE = true
	var a := _attack(EnemyAttackData.Kind.SLAM, 2, 0.5, ME + Vector2(80, 0))
	var inf := _inf(a)
	BotSight.put([inf], 5.0)
	assert_vector(a.target_point).is_equal(ME)
	assert_vector(BotSight.truth(func() -> Vector2: return a.target_point)).is_equal(ME + Vector2(80, 0))
	assert_vector(a.target_point).is_equal(ME)
	BotSight.back()
	assert_vector(a.target_point).is_equal(ME + Vector2(80, 0))


## 진짜 전장에서 피하기 한 틱 전체: 내닫기가 없어 걸어 피하는 방향이 숨은 자리에 갈리나.
func test_whole_dodge_step_is_blind_to_the_hidden_spot() -> void:
	BossSim.reset_globals()
	var sim := StageSim.new(self)
	await sim.setup_stage(ResourceLoader.load(STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, 11)
	BotMetrics.begin(sim)  # 셈 칸 (앞 시험이 남긴 것에 기대지 않게)
	var foe := sim.spawner.spawn_at(preload("res://data/enemies/waegun_soldier.tres"), sim.player.global_position + Vector2(90.0, 0.0))
	var me := sim.player.global_position
	for on: bool in [false, true]:
		BotSight.HIDE = on
		var ways := []
		for off: Vector2 in [Vector2(30, 0), Vector2(-30, 40)]:
			var inf := _inf(_attack(EnemyAttackData.Kind.SLAM, 2, 0.1, me + off))
			inf.merge({"e": foe, "me": me + Vector2(5, 0), "body": foe.global_position, "plan": "now", "no_dash": true}, true)
			sim.player.set_move_input(Vector2.ZERO)
			assert_str(BotDecision._dodge(sim, [inf], 5.0)).is_equal("walk")
			assert_vector((inf["a"] as EnemyAttack).target_point).is_equal(me + off)
			ways.append(sim.player.move_input)
		assert_bool((ways[0] as Vector2).is_equal_approx(ways[1])).is_equal(on)
	sim.free_all()
	BossSim.reset_globals()


func test_the_edge_spot_says_which_way_but_not_how_far() -> void:
	var half := Vector2(165, 293)
	for at: Vector2 in [Vector2(400, 30), Vector2(-260, 700), Vector2(10, -900)]:
		var near := BotSight.edge_spot(Vector2(20, 10), at, Vector2.ZERO, half)
		var far := BotSight.edge_spot(Vector2(20, 10), BotBlind.outward(at, Vector2(20, 10)), Vector2.ZERO, half)
		assert_vector(near).is_equal(far)
		assert_bool(absf(near.x) > half.x or absf(near.y) > half.y).is_true()  # 여전히 화면 밖
		assert_float(absf((near - Vector2(20, 10)).angle_to(at - Vector2(20, 10)))).is_less(deg_to_rad(3.0))


func test_moved_enemies_come_back_to_the_very_same_spot() -> void:
	var up: Node2D = auto_free(Node2D.new())
	up.position = Vector2(13.7, -211.3)
	up.rotation = 0.3
	add_child(up)
	var n := Node2D.new()
	up.add_child(n)
	n.position = Vector2(101.123, 77.77)
	var was := n.position
	var k := BotSwap.mark()
	BotSwap.put(n, &"position", Vector2(900.1, -3.3))
	assert_vector(BotSwap.real(func() -> Vector2: return n.position)).is_equal(was)
	BotSwap.back_to(k)
	assert_bool(n.position == was).is_true()


## 막 뜬 바닥을 늦게 볼 때: 뜨기 앞에는 짚은 자리만 눈에 담긴다 (숨은 자리가 나중에도 안 샌다).
func test_the_eye_never_keeps_a_spot_the_floor_did_not_show() -> void:
	BotSight.HIDE = true
	BotSight.TRACK = true
	var a := _attack(EnemyAttackData.Kind.SLAM, 1, 0.8, ME + Vector2(70, 0))
	var inf := {"a": a, "me": ME, "body": Vector2.ZERO}
	BotSight.keep(inf, a, true, 5.0)
	assert_vector(inf["hist"][0][3]).is_equal(BotSight.guess_center(a.data, Vector2.ZERO, ME))
	a._timer = 0.1  # 바닥이 떴다
	BotSight.keep(inf, a, true, 5.7)
	assert_vector(inf["hist"][-1][3]).is_equal(ME + Vector2(70, 0))


## 가려 놓은 자리에는 진짜 거리가 끝자리로도 안 남는다: 어디서 옮겨도 똑같은 자리다.
func test_a_veiled_spot_keeps_no_trace_of_the_true_one() -> void:
	var up := auto_free(Node2D.new()) as Node2D
	add_child(up)
	var n := Node2D.new()
	up.add_child(n)
	var got := {}
	for i in 40:
		n.position = Vector2(311.37 * i, -97.13 * i)
		var k := BotSwap.mark()
		BotSwap.move(n, Vector2(812.3456, -433.217))
		got[n.global_position] = true
		BotSwap.back_to(k)
	assert_int(got.size()).is_equal(1)


## 관문이 자리를 흔들면 (BotSight.shake) 물체는 그대로고 답만 바뀐다: 같은 쪽 더 먼 자리라 봇이 아는 자리는 같다.
func test_the_gate_shakes_the_answer_not_the_body() -> void:
	var n := auto_free(Node2D.new()) as Node2D
	add_child(n)
	n.position = Vector2(700, 20)
	var got := BotBlind._farther(n, n.global_position, Vector2.ZERO, "off")
	assert_float(got.length()).is_greater(n.global_position.length() + 100.0)
	assert_vector(n.position).is_equal(Vector2(700, 20))
	assert_vector(BotBlind._farther(n, Vector2(700, 20), Vector2.ZERO, "arrow")).is_equal(Vector2(700, 20))
	var half := Vector2(165, 293)
	assert_vector(BotSight.edge_spot(Vector2.ZERO, got, Vector2.ZERO, half)).is_equal(BotSight.edge_spot(Vector2.ZERO, Vector2(700, 20), Vector2.ZERO, half))
