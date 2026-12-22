extends GdUnitTestSuite
## 손 여섯의 표 (BotProfile, 12-22): 칸이 모두 있고, 실력 차례가 값에서 지켜지는지 (잘하는 ≥ 사람 ≥ 못하는 ≥ 마구), 답을 아는 규칙, 놓칠 확률.
## 값 자체의 옳고 그름이 아니라 '표가 스스로 어긋나지 않는지'만 본다 (값의 까닭은 bot_profile.gd 주석).

const KEYS := ["dodge", "react", "miss", "crowd", "offscreen", "edge_err", "aim_err", "walk", "dash_at", "wait_out", "panic", "dash_atk",
	"counter", "counter_delay", "charge", "answer", "cards"]


func test_six_hands_all_keys() -> void:
	assert_array(BotProfile.HANDS.keys()).contains_exactly_in_any_order(["mash", "sloppy", "human", "reader", "good", "machine", "dashfirst"])
	for h: String in BotProfile.HANDS:
		for k: String in KEYS:
			assert_bool((BotProfile.HANDS[h] as Dictionary).has(k)).override_failure_message("%s.%s" % [h, k]).is_true()
		assert_bool(BotProfile.HANDS[h]["dash_at"] in ["last", "notice"]).is_true()
		assert_bool(BotProfile.HANDS[h]["dash_atk"] in ["off", "full", "spam"]).is_true()
		assert_bool(BotProfile.HANDS[h]["answer"] in ["always", "after_fail", "rare", "never", "read"]).is_true()
		assert_bool(BotProfile.HANDS[h]["cards"] in ["first", "random", "damage"]).is_true()


func test_skill_order_in_values() -> void:
	var g := BotProfile.of("good")
	var h := BotProfile.of("human")
	var s := BotProfile.of("sloppy")
	var m := BotProfile.of("machine")
	for pair: Array in [[m, g], [g, h], [h, s]]:  # 앞 손이 뒷손보다 못하지 않다
		var a: Dictionary = pair[0]
		var b: Dictionary = pair[1]
		assert_float(float(a["react"][1])).is_less_equal(float(b["react"][1]))
		assert_float(float(a["react"][0])).is_less_equal(float(b["react"][0]))
		assert_float(float(a["miss"])).is_less_equal(float(b["miss"]))
		assert_float(float(a["crowd"])).is_less_equal(float(b["crowd"]))
		assert_float(float(a["aim_err"])).is_less_equal(float(b["aim_err"]))
		assert_float(float(a["edge_err"])).is_less_equal(float(b["edge_err"]))
		assert_float(float(a["counter"])).is_greater_equal(float(b["counter"]))
		assert_float(float(a["counter_delay"][1])).is_less_equal(float(b["counter_delay"][1]))
		assert_float(float(a["panic"])).is_less_equal(float(b["panic"]))
	assert_bool(BotProfile.of("mash")["dodge"]).is_false()
	assert_str(BotProfile.of("mash")["answer"]).is_equal("never")
	assert_bool(BotProfile.of("mash")["charge"]).is_false()
	assert_str(BotProfile.of("machine")["dash_atk"]).is_equal(BotProfile.of("good")["dash_atk"])  # 천장이 good보다 수단이 적지 않게


func test_dashfirst_is_human_with_other_habits() -> void:
	var h := BotProfile.of("human")
	var d := BotProfile.of("dashfirst")
	for k: String in ["react", "miss", "crowd", "offscreen", "edge_err", "aim_err", "counter", "counter_delay", "charge", "answer", "cards"]:
		assert_that(d[k]).override_failure_message(k).is_equal(h[k])
	assert_bool(d["walk"]).is_false()
	assert_str(d["dash_at"]).is_equal("notice")


func test_unknown_hand_is_human_and_copy_is_safe() -> void:
	var x := BotProfile.of("nobody")
	assert_that(x).is_equal(BotProfile.HANDS["human"])
	x["miss"] = 0.9
	assert_float(float(BotProfile.HANDS["human"]["miss"])).is_equal(0.05)


func test_answer_knowledge() -> void:
	assert_bool(BotAnswer.knows("always", 0, 0.99)).is_true()
	assert_bool(BotAnswer.knows("never", 5, 0.0)).is_false()
	assert_bool(BotAnswer.knows("after_fail", 0, 0.0)).is_false()  # 사람 손: 한 번 당하기 전엔 모름
	assert_bool(BotAnswer.knows("after_fail", 1, 0.99)).is_true()
	assert_bool(BotAnswer.knows("rare", 3, BotProfile.ANSWER_RARE - 0.01)).is_true()
	assert_bool(BotAnswer.knows("rare", 3, BotProfile.ANSWER_RARE + 0.01)).is_false()
	assert_bool(BotAnswer.pre_break("always", 0)).is_true()
	assert_bool(BotAnswer.pre_break("after_fail", 0)).is_false()
	assert_bool(BotAnswer.pre_break("after_fail", 1)).is_true()
	assert_bool(BotAnswer.pre_break("rare", 9)).is_false()
	assert_bool(BotAnswer.pre_break("never", 9)).is_false()


func test_miss_chance() -> void:
	assert_float(BotEyes.miss_chance(0.05, 0.08, 1)).is_equal_approx(0.05, 0.0001)
	assert_float(BotEyes.miss_chance(0.05, 0.08, 3)).is_equal_approx(0.21, 0.0001)
	assert_float(BotEyes.miss_chance(0.2, 0.12, 20)).is_equal_approx(BotProfile.MISS_CAP, 0.0001)
	assert_float(BotEyes.miss_chance(1.0, 0.0, 1)).is_equal(1.0)  # 마구 치는 손: 늘 놓침 (상한을 넘음)
	assert_float(BotEyes.miss_chance(0.0, 0.0, 9)).is_equal(0.0)


func test_card_branch_first() -> void:
	var a := UpgradeDef.new()
	a.branch = &"wave"
	var b := UpgradeDef.new()
	b.branch = &"blade"
	assert_int(BotCardPick.branch_index([a, b], &"blade")).is_equal(1)
	assert_int(BotCardPick.branch_index([a, b], &"wave")).is_equal(0)
	assert_int(BotCardPick.branch_index([a, b], &"earth")).is_equal(-1)  # 없으면 손의 고르기로
	assert_int(BotCardPick.branch_index([a, b], &"")).is_equal(-1)


## 봇 3판: 광폭 고리 띠 — 안쪽은 그대로, 밖은 기다림, 띠 안이면 가까운 안전한 쪽으로 (안쪽이 너무 좁으면 늘 밖으로).
func test_ring_plan() -> void:
	assert_str(BotFloorSee.ring_plan(100.0, 300.0, 450.0)).is_equal("in")
	assert_str(BotFloorSee.ring_plan(500.0, 300.0, 450.0)).is_equal("out")
	assert_str(BotFloorSee.ring_plan(320.0, 300.0, 450.0)).is_equal("go_in")
	assert_str(BotFloorSee.ring_plan(430.0, 300.0, 450.0)).is_equal("go_out")
	assert_str(BotFloorSee.ring_plan(35.0, 30.0, 180.0)).is_equal("go_out")
