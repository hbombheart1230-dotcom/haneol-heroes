extends GdUnitTestSuite
## 피할 틈 셈 (BotWindow)과 반응만 줄인 갈래 (BotReactCut): 잰 것이 봇의 다른 손을 안 바꾸는지.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")


func test_only_the_noticing_time_is_cut() -> void:
	var p := BotPersona.sample(3)
	p["pose_react"] = 0.4
	var q := p.duplicate(true)
	BotReactCut.cut(q, 0.5)
	for k: String in p:
		if k in BotReactCut.KEYS:
			continue
		assert_that(q[k]).is_equal(p[k])
	assert_float(q["react"][0]).is_equal_approx(float(p["react"][0]) * 0.5, 0.0001)
	assert_float(q["react"][1]).is_equal_approx(float(p["react"][1]) * 0.5, 0.0001)
	assert_float(q["react_tail"]).is_equal_approx(float(p["react_tail"]) * 0.5, 0.0001)
	assert_float(q["pose_react"]).is_equal_approx(0.2, 0.0001)


func test_off_unless_asked() -> void:
	assert_float(BotReactCut.X).is_equal(1.0)
	var p := BotPersona.sample(3)
	var q := p.duplicate(true)
	BotReactCut.cut(q, 1.0)
	assert_that(q).is_equal(p)


func test_kinds() -> void:
	assert_str(BotWindow.kind(0.05, 0.0)).is_equal("틈없음")
	assert_str(BotWindow.kind(0.5, 0.05)).is_equal("늦음")
	assert_str(BotWindow.kind(0.5, 0.3)).is_equal("판단")


func test_a_tell_counts_only_when_the_hero_stood_in_it() -> void:
	BotWindow.reset()
	var win := {"free": 0.4, "act": 0.05, "first": 0.1, "in": false, "block": {"톡": 0.2}}
	BotWindow.ended({"seen": 1.0, "notice": 1.6, "missed": false, "win": win}, 1.7)
	assert_int(BotWindow.c["tell"]["n"]).is_equal(0)
	win["in"] = true
	BotWindow.ended({"seen": 1.0, "notice": 1.6, "missed": false, "win": win}, 1.7)
	var t: Dictionary = BotWindow.c["tell"]
	assert_int(t["n"]).is_equal(1)
	assert_int(t["no_free"]).is_equal(0)
	assert_int(t["no_act"]).is_equal(1)
	assert_float(t["late"]).is_equal_approx(0.6, 0.0001)
	assert_float(BotWindow.c["block"]["톡"]).is_equal_approx(0.2, 0.0001)
	BotWindow.reset()


func test_the_pair_arm_is_bot_25_with_one_change() -> void:
	assert_that(PairRun.ARMS["quick"]).is_equal({"ver": "v25", "HH_BOT_REACTX": "0.5"})
	assert_that(PairRun.ARMS["tied"]).is_equal({"ver": "v25", "HH_BOT_TAPFLICK": "0"})
