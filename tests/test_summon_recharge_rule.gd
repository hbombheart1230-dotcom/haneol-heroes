extends GdUnitTestSuite
## 함께 싸우기가 다시 차는 규칙 (HomeSummonData.recharge_rule, 12-24): "events" = 아군 지원(AllyCallRules)과 같은 때, "clock" = 60초 시계.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _rules(rule: StringName) -> HomeSummonRules:
	var d := HomeSummonData.get_default().duplicate() as HomeSummonData
	d.recharge_rule = rule
	var hs: Array = HEROES.map(func(id: String) -> HeroData: return load("res://data/heroes/%s.tres" % id))
	var r := HomeSummonRules.new(d)
	assert_bool(r.begin(hs, hs[0], &"manchuria_395")).is_true()
	return r


func _ally() -> AllyCallRules:
	return AllyCallRules.new(AllyCallData.get_default())


func test_the_game_uses_the_ally_call_rule() -> void:
	assert_str(String(HomeSummonData.get_default().recharge_rule)).is_equal("events")


## 같은 순서로 쓰고 채우면 두 단추가 늘 같은 때 차 있다. 판에 많아야 세 번.
func test_events_rule_matches_the_ally_call_at_every_step() -> void:
	for boss_first: bool in [true, false]:
		var s := _rules(&"events")
		var a := _ally()
		var uses := 0
		for step: String in (["use", "wait", "boss", "use", "low", "use", "wait"] if boss_first else ["use", "low", "use", "wait", "boss", "use", "wait"]):
			match step:
				"use":
					assert_bool(s.use()).is_true()
					assert_bool(a.use()).is_true()
					uses += 1
				"wait":
					assert_bool(s.tick(500.0)).is_false()  # 시계로는 안 찬다
					a.tick(500.0)
				"boss":
					assert_bool(s.on_boss()).is_equal(a.boss_refill())
				"low":
					assert_bool(s.refill()).is_equal(a.refill())
			assert_bool(s.can_use()).override_failure_message(step).is_equal(a.ready())
		assert_int(uses).is_equal(3)
		assert_bool(s.can_use()).is_false()


func test_events_rule_unused_charge_does_not_stack_at_the_boss() -> void:
	var s := _rules(&"events")
	assert_bool(s.on_boss()).is_false()
	assert_int(s.charges).is_equal(1)
	assert_bool(s.use()).is_true()
	assert_bool(s.on_boss()).is_false()  # 대장 덤은 판마다 한 번
	assert_bool(s.can_use()).is_false()


func test_clock_rule_still_fills_by_time() -> void:
	var s := _rules(&"clock")
	assert_bool(s.use()).is_true()
	assert_bool(s.on_boss()).is_false()
	assert_bool(s.tick(s.data.recharge_time + 0.1)).is_true()
	assert_bool(s.can_use()).is_true()
