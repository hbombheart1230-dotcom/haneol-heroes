extends GdUnitTestSuite
## 떨어지는 바위와 쓰러지는 대나무 (33): 치는 틀에 맞는 자리에 닿고, 다 되면 사라진다.


func test_the_bamboo_lies_on_its_lane_when_it_strikes() -> void:
	var d := load("res://data/stages/hazards/bamboo_fall.tres") as BattleEventData
	var s := Vector2(1500, 900)
	for deg: float in [-60.0, 0.0, 35.0, 60.0]:
		for i in d.drop.stems:
			var pts := EventDropFx.stem(s, deg_to_rad(deg), d.length, d.half_width, i, d.drop.stems, 0.0, d.drop.fall_time, 0.0)
			for p in pts:
				assert_bool(EventPlan.covers(d, s, deg_to_rad(deg), p, 0.5)).override_failure_message("%d도 줄기 %d %s" % [deg, i, p - s]).is_true()
			var up := EventDropFx.stem(s, deg_to_rad(deg), d.length, d.half_width, i, d.drop.stems, d.drop.fall_time, d.drop.fall_time, 0.0)
			assert_float(up[7].x).is_equal_approx(up[0].x, 0.5)  # 처음엔 서 있다


func test_the_drop_comes_late_and_clears() -> void:
	for id: String in ["yodong_rockfall", "bamboo_fall"]:
		var d := load("res://data/stages/hazards/%s.tres" % id) as BattleEventData
		assert_float(d.drop.fall_time).is_less(d.warn_time)
		assert_float(EventDropFx.fell(0.0, d.drop.fall_time, 1.7)).is_equal(1.0)
		assert_float(EventDropFx.fell(d.drop.fall_time, d.drop.fall_time, 1.7)).is_equal(0.0)
		var hz := auto_free(StageHazards.new()) as StageHazards
		add_child(hz)
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		ev.set_physics_process(false)
		assert_bool(ev.drop.visible).is_false()
		ev.begin_warn()
		assert_bool(ev.drop.visible).is_true()
		ev.strike()
		ev.drop._process(ev.drop.life() + 0.01)
		assert_bool(ev.drop.visible).is_false()
