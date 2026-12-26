extends GdUnitTestSuite
## 걷는 손 (BotWalkHand, 12-26): 끄면 앞 봇 그대로, 켜면 고른 방향을 쥐고 있고, 방향과 끝을 틀리게 본다.

var _on: bool
var _p: Dictionary


func before_test() -> void:
	_on = BotWalkHand.ON
	_p = BotHands.P
	BotHands.P = BotProfile.of("human").duplicate()
	_hand(0.15, 0.0, 0.0)
	BotWalkHand.ON = true
	BotWalkHand.reset()


func after_test() -> void:
	BotWalkHand.ON = _on
	BotHands.P = _p


func _hand(hold: float, dir: float, edge: float) -> void:
	BotHands.P.merge({"wh_hold": hold, "wh_dir": dir, "wh_edge": edge}, true)


func _circle(radius: float) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.radius = radius
	var a := EnemyAttack.new(d)
	a.aim_origin = Vector2.ZERO
	a.aim_dir = Vector2.RIGHT
	return a


func _inf(n := 0) -> Dictionary:
	return {"serial": [1, n], "plan": "walk"}


func test_perfect_hand_equals_find() -> void:
	var a := _circle(150.0)
	var inf := _inf()
	assert_str(BotWalkHand.step(inf, a, Vector2(0, 100), [], [], 5.0)).is_equal("walk")
	assert_vector(inf["wh"]["dir"]).is_equal_approx(BotWalkOut.find(a, Vector2(0, 100))["dir"], Vector2.ONE * 0.001)
	assert_str(BotWalkHand.step(_inf(), a, Vector2(0, 170), [], [], 5.0)).is_equal("out")


func test_holds_until_next_look() -> void:
	var a := _circle(150.0)
	var inf := _inf()
	BotWalkHand.step(inf, a, Vector2(0, 100), [], [], 5.0)
	var d: Vector2 = inf["wh"]["dir"]
	a.aim_origin = Vector2(0, 200)  # 예고가 반대쪽으로 옮겨 갔다: 다시 보기 전에는 모른다
	assert_str(BotWalkHand.step(inf, a, Vector2(0, 100), [], [], 5.1)).is_equal("walk")
	assert_vector(inf["wh"]["dir"]).is_equal(d)
	BotWalkHand.step(inf, a, Vector2(0, 100), [], [], 5.16)
	assert_float((inf["wh"]["dir"] as Vector2).dot(d)).is_less(0.0)
	assert_int(BotWalkHand.c["look"]).is_equal(2)


func test_looks_again_before_dash() -> void:
	var a := _circle(150.0)
	var inf := _inf()
	BotWalkHand.step(inf, a, Vector2(0, 100), [], [], 5.0)
	assert_str(BotWalkHand.step(inf, a, Vector2(0, 170), [], [], 5.05)).is_equal("walk")
	assert_str(BotWalkHand.step(inf, a, Vector2(0, 170), [], [], 5.05, true)).is_equal("out")


## 방향이 빗나간 폭이 적은 값만큼, 같은 열쇠는 같은 값.
func test_direction_error_size() -> void:
	_hand(0.15, 20.0, 0.0)
	var a := _circle(150.0)
	var want: Vector2 = BotWalkOut.find(a, Vector2(0, 100))["dir"]
	var sq := 0.0
	for i in 400:
		var d: Vector2 = BotWalkHand.look([7, i], 0, a, Vector2(0, 100), [], [])["dir"]
		sq += pow(rad_to_deg(want.angle_to(d)), 2.0)
	assert_float(sqrt(sq / 400.0)).is_between(17.0, 23.0)
	assert_dict(BotWalkHand.look([7, 3], 0, a, Vector2(0, 100), [], [])).is_equal(BotWalkHand.look([7, 3], 0, a, Vector2(0, 100), [], []))
	assert_float(absf(rad_to_deg(Vector2.RIGHT.angle_to(BotWalkHand.pushed(Vector2.RIGHT, 28.0, 9.0))))).is_equal_approx(BotWalkHand.DIR_MAX, 0.01)


## 끝을 틀리게 보면 아직 안인데 나왔다고 믿을 때가 있고, 거리가 0이면 틀릴 것이 없다.
func test_edge_error() -> void:
	assert_vector(BotWalkHand.felt(Vector2(3, 4), 0.0, 0.2, Vector2(2, 2))).is_equal(Vector2(3, 4))
	assert_vector(BotWalkHand.felt(Vector2.ZERO, 100.0, 0.1, Vector2(1, -1))).is_equal_approx(Vector2(10, -10), Vector2.ONE * 0.001)
	_hand(0.15, 0.0, 0.9)
	for i in 100:
		BotWalkHand.look([9, i], 0, _circle(150.0), Vector2(0, 100), [], [])
	assert_int(BotWalkHand.c["early"]).is_between(1, 90)


## 끄면 손 칸이 생기지 않고 걷는 손이 나서지 않는다. 켜면 잘하는 사람일수록 오차가 작다.
func test_off_and_people() -> void:
	var good := {}
	var poor := {}
	BotWalkHand.add_axes(good, 20)
	BotWalkHand.add_axes(poor, 21)
	for k: String in BotWalkHand.AXES:
		assert_float(good[k]).is_less(poor[k])
		assert_float(good[k]).is_greater_equal(BotWalkHand.AXES[k][0])
		assert_float(poor[k]).is_less_equal(BotWalkHand.AXES[k][1])
	var inf := _inf()
	assert_bool(BotWalkHand.holds(inf)).is_false()  # 아직 안 봤다
	BotWalkHand.step(inf, _circle(150.0), Vector2(0, 100), [], [], 5.0)
	assert_bool(BotWalkHand.holds(inf)).is_true()
	BotWalkHand.ON = false
	assert_bool(BotWalkHand.holds(inf)).is_false()
	var none := {}
	BotWalkHand.add_axes(none, 20)
	assert_dict(none).is_empty()
