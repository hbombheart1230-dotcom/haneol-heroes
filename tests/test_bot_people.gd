extends GdUnitTestSuite
## 봇 25의 스물네 사람 (BotPeople): 손 버릇이 실력과 안 엮이게 세 무리에 똑같이 섞였나.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")


func test_off_unless_asked() -> void:
	assert_bool(BotPeople.ON).is_false()
	assert_float(BotPace.cycle()).is_equal(BotPace.CYCLE)
	assert_str(BotVersion.pick("", "HH_BOT_PEOPLE", true, true, true, true)).is_equal("")
	assert_str(BotVersion.pick("", "HH_BOT_PEOPLE", true, true, true, true, true)).is_equal("1")
	assert_str(BotVersion.pick("", "HH_BOT_WALKTAP", true, true, true, true, true)).is_equal("1")
	assert_str(BotHands.base_of("v25persona28")).is_equal("persona28")


## 무리마다 여덟, 앞 무리의 가장 잘하는 사람도 뒤 무리의 가장 서툰 사람보다 못한다.
func test_three_groups_by_skill() -> void:
	var skill := [[], [], []]
	for i in BotPeople.ALL:
		(skill[BotPeople.seat_of(i)[0]] as Array).append(BotPersona.factors(i).x)
	for g in 3:
		assert_int((skill[g] as Array).size()).is_equal(BotPeople.GROUP)
	assert_float(skill[0].max()).is_less(skill[1].min())
	assert_float(skill[1].max()).is_less(skill[2].min())
	assert_array(BotPeople.seat_of(21)).is_empty()  # 끝 사람은 표에 안 든다


## 버릇은 무리마다 똑같이: 멈춤 여덟 자리, 아는 사람 넷, 무리 먼저 둘, 소리 끈 사람 둘. 아는 사람의 멈춤 평균이 모르는 사람과 같다.
func test_habits_are_the_same_mix_in_every_group() -> void:
	var pauses := [[], [], []]
	var knows := [[], [], []]
	var n := {"crowd": [0, 0, 0], "deaf": [0, 0, 0]}
	for i in BotPeople.ALL:
		var g: int = BotPeople.seat_of(i)[0]
		pauses[g].append(BotPeople.pause_of(i))
		if BotPeople.has(i, BotPeople.KNOWS):
			knows[g].append(BotPeople.pause_of(i))
		n["crowd"][g] += 1 if BotPeople.has(i, BotPeople.CROWD) else 0
		n["deaf"][g] += 1 if BotPeople.has(i, BotPeople.DEAF) else 0
	for g in 3:
		pauses[g].sort()
		assert_array(pauses[g]).is_equal(pauses[0])
		assert_float(pauses[g][0]).is_between(BotPeople.ENDS.x, 0.18)
		assert_float(pauses[g][7]).is_between(0.32, BotPeople.ENDS.y)
		assert_int(knows[g].size()).is_equal(4)
		assert_float(mean(knows[g])).is_equal_approx(BotPeople.MU, 0.01)
		assert_float(mean(pauses[g])).is_equal_approx(BotPeople.MU, 0.01)
	assert_array(n["crowd"]).is_equal([2, 2, 2])
	assert_array(n["deaf"]).is_equal([2, 2, 2])


static func mean(v: Array) -> float:
	return v.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / v.size()


## 더한 넷은 앞사람과 다른 사람이고, 앞 스물넷은 그대로다.
func test_the_added_four_are_new_people() -> void:
	var seen := {}
	for i in BotPeople.ALL:
		seen[str(BotPersona.factors(i))] = true
		assert_int(BotPersona.index_of("persona%d" % i)).is_equal(i)
	assert_int(seen.size()).is_equal(24)
	assert_float(BotPersona.halton(21, 2)).is_equal_approx(0.65625, 0.00001)
	assert_float(BotPersona.factors(25).x).is_equal_approx(BotPersona.probit(0.65625), 0.0001)


## 전장마다 스물넷이 한 판씩, 전장이 다르면 같은 씨앗을 다른 사람이 한다.
func test_everyone_plays_every_stage_once() -> void:
	for cell: String in ["hansan_1592-", "myeongnyang_1597-", "noryang_1598-", "manchuria_395-", "silla_relief_400-", "yodong_402-", "tsushima_1419-", "four_garrisons_1443-",
			"gyeongbokgung_1433-", "chochungdo-", "hansan_1592-shin_saimdang", "manchuria_395-sejong"]:
		var seen := {}
		for k in 24:
			seen[PairRun.hand_for("v25", 11 + 7 * (k + PairRun.turn_of(cell, true, "v25")), 11, 1)] = true
		assert_int(seen.size()).is_equal(24)
	assert_str(PairRun.hand_for("v24", 11, 11, 3)).is_equal("v24persona0")


## 목록으로 앉혀도 (v25panel) 옛 여덟이 아니라 스물넷이 한 번씩.
func test_the_panel_list_seats_all_twenty_four() -> void:
	var seen := {}
	for k in 24:
		seen[BotHands.hand_of("v25panel", 11 + 7 * k, 1)] = true
	assert_int(seen.size()).is_equal(24)
	for i in BotPeople.ALL:
		assert_bool(seen.has("v25persona%d" % i)).is_true()
	assert_str(BotHands.hand_of("v25panel", 11 + 7 * 24, 1)).is_equal("")
	assert_str(BotHands.hand_of("v24panel", 11 + 7 * 8, 1)).is_equal("")  # 앞 봇은 기준 여덟 그대로


## 관문 72판의 씨앗 (난이도마다 [처음 둘, 새 여섯]): 스물넷이 모두 앉는다.
func test_the_gate_seats_everyone() -> void:
	var seen := {}
	for from: Array in [[11, 2], [25, 2], [39, 2], [53, 6], [95, 6], [137, 6]]:
		for k in int(from[1]):
			seen[PairRun.hand_for("v25", int(from[0]) + 7 * k, 11, 1)] = true
	assert_int(seen.size()).is_equal(24)


## 판 줄의 손이 맡긴 사람의 것이 아니거나 자리 표와 다르면 그 판은 안 센다.
func test_a_game_counts_only_with_the_right_hand() -> void:
	var line := "[bot] x seed 11: bot=v25persona3 parts=a start= build= | {\"lift\":{\"people\":{\"who\":3,\"ok\":%s}}}"
	assert_bool(PairRun.seated(line % "true", "v25persona3")).is_true()
	assert_bool(PairRun.seated(line % "false", "v25persona3")).is_false()
	assert_bool(PairRun.seated(line % "true", "v25persona4")).is_false()
	assert_bool(PairRun.seated("[bot] x seed 11: bot=v24persona3 parts=a | {}", "v24persona3")).is_true()


## 걷고 싶은데 30초 넘게 이어서 선 판은 오류다.
func test_a_frozen_hand_is_an_error() -> void:
	var line := "[bot] x seed 11: bot=v25persona3 parts=a | {\"lift\":{\"hand\":{\"stand_max\":%d}}}"
	assert_float(PairRun.frozen(line % 1800)).is_equal(0.0)
	assert_float(PairRun.frozen(line % 1860)).is_equal_approx(31.0, 0.001)


## 적히는 것은 봇이 쓰는 값이다: 멈춤을 다르게 걸면 ok가 꺼진다.
func test_the_record_shows_the_hand_in_use() -> void:
	var keep := [BotPeople.ON, BotHands.NAME, BotPace._pause, BotPace._gap, BotPace.WALK_TAP, BotPace.FLICK, BotTarget.STYLE, BotHands.P]
	BotPeople.ON = true
	BotPace.WALK_TAP = true
	BotPace.FLICK = true
	for i in BotPeople.ALL:
		BotHands.NAME = "persona%d" % i
		BotPace._pause = -1.0
		BotPace._gap = -1.0
		BotTarget.STYLE = "crowd" if BotPeople.has(i, BotPeople.CROWD) else ""
		BotHands.P = {"ear": 0.0 if BotPeople.has(i, BotPeople.DEAF) else 1.0}
		assert_bool(BotPeople.report()["ok"]).is_true()
	BotPace._pause = 0.5
	assert_bool(BotPeople.report()["ok"]).is_false()
	BotPeople.ON = keep[0]
	BotHands.NAME = keep[1]
	BotPace._pause = keep[2]
	BotPace._gap = keep[3]
	BotPace.WALK_TAP = keep[4]
	BotPace.FLICK = keep[5]
	BotTarget.STYLE = keep[6]
	BotHands.P = keep[7]


## 톡 때문에 뜬 손은 서서 이어 두드리고, 모으기를 떼어 뜬 손은 아직 못 친다.
func test_taps_go_on_while_standing() -> void:
	var keep := [BotPeople.ON, BotLift.ON, BotLift._until, BotLift._tap_end]
	BotLift.ON = true
	for x: Array in [[true, 1.3, 1.3, true], [true, 1.3, 1.0, false], [false, 1.3, 1.3, false], [true, 0.9, 0.9, true]]:
		BotPeople.ON = x[0]
		BotLift._until = x[1]
		BotLift._tap_end = x[2]
		assert_bool(BotLift.may_combo(1.1)).is_equal(x[3])
	BotPeople.ON = keep[0]
	BotLift.ON = keep[1]
	BotLift._until = keep[2]
	BotLift._tap_end = keep[3]
