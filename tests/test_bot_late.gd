extends GdUnitTestSuite
## 봇 22-사람 후보 3 (12-26): 반응의 흔들림 폭 (BotSpread)과 알아채기 전 맞음의 까닭 셈 (BotLate)의 순수 시험.

const CALM := {"t0": 10.0, "slow": 0.0, "pose": 0.0, "cover": false, "multi": false, "behind": false, "swing": false, "charge": false, "hurt": false}


func test_every_person_keeps_the_mean_and_gets_the_human_width() -> void:
	for i in BotPersona.N:
		var p := BotPersona.sample(i)
		var before := BotSpread.stats(p["react"], float(p["react_tail"]))
		BotSpread.apply(p)
		var after := BotSpread.stats(p["react"], float(p["react_tail"]))
		assert_float(after.x).is_equal_approx(before.x, 0.005)
		assert_float(after.y / after.x).is_between(0.27, 0.32)
		assert_float(float(p["react"][0])).is_greater_equal(BotSpread.LEAST - 0.0001)
		assert_float(float(p["react"][1])).is_greater(float(p["react"][0]))


func test_named_hands_do_not_change() -> void:
	var p := BotProfile.of("human")
	var was := str(p)
	BotSpread.apply(p)
	assert_str(str(p)).is_equal(was)


func test_marks_name_what_was_there() -> void:
	assert_array(Array(BotLate.marks(CALM, 10.0, false, 11.0, 0.5))).is_empty()
	var lt := CALM.duplicate()
	lt["multi"] = true
	lt["slow"] = 0.1
	assert_array(Array(BotLate.marks(lt, 10.4, true, 10.45, 0.5))).contains_exactly_in_any_order(["multi", "off", "relook", "slow", "short"])


## 하나만 없었으면 알아챘을까: 0.2초 모자랐으면 0.1초 느린 반응은 까닭이 못 되고, 0.4초 늦게 화면에 든 것은 까닭이다.
func test_fix_needs_to_cover_the_gap() -> void:
	var lt := CALM.duplicate()
	lt["slow"] = 0.1
	assert_array(Array(BotLate.fixes(lt, 10.4, 0.0, 0.2))).contains_exactly(["off"])
	assert_array(Array(BotLate.fixes(lt, 10.0, 0.0, 0.2))).is_empty()
	assert_array(Array(BotLate.fixes(lt, 10.0, 0.3, 0.1))).contains_exactly_in_any_order(["relook", "slow"])
