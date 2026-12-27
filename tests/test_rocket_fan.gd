extends GdUnitTestSuite
## 경복궁 주화 부채 (33): 데이터가 맞물림, 쓸어 가는 부채는 왼쪽 → 오른쪽으로 떠나고 마지막 한꺼번에는 쓸기 뒤에, 주화 한 발씩 다른 때·방향·흔들림·길이, 몇 발은 비뚤게.

const EVENT := preload("res://data/stages/setpieces/gyeongbok_juhwa.tres")
const SIZE := Vector2(660, 1174)


func _d() -> RocketFanSceneData:
	return EVENT.show.scene as RocketFanSceneData


func _fan() -> SetPieceFan:
	return EVENT.sweep.strokes[0] as SetPieceFan


func test_data_is_consistent() -> void:
	var d := _d()
	assert_object(_fan()).is_not_null()
	assert_float(EVENT.warn_time + _fan().from_u).override_failure_message("첫 발은 예고 안에서").is_greater(0.0)
	assert_float(EVENT.warn_time + d.finale_u - d.finale_spread).is_greater(0.0)
	assert_float(d.finale_u).override_failure_message("한꺼번에는 쓸기 뒤").is_greater(_fan().to_u)
	assert_array(d.warm_textures()).is_not_empty()
	for k: String in ["rockets", "finale", "finale_u", "finale_spread", "origin", "fan_from_deg", "fan_to_deg", "speed", "reach_w", "wobble", "wobble_hz", "crooked_share", "crooked_deg", "jitter_deg", "rocket_len", "rocket_width", "rocket_tex", "shaft_color", "tube_color", "flame_tex", "flame_color", "flame_size", "smoke_tex", "smoke_color", "smoke_life", "smoke_width", "smoke_points", "smoke_drift", "shake", "seed_value"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()


func test_sweep_leaves_left_to_right_then_finale_goes_together() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	var at: PackedFloat32Array = r["at"]
	var dirs: PackedFloat32Array = r["dir"]
	assert_int(at.size()).is_equal(d.rockets + d.finale)
	var left := 0.0
	var right := 0.0
	for i in d.rockets:
		if i < 6:
			left += at[i] / 6.0
		if i >= d.rockets - 6:
			right += at[i] / 6.0
	assert_float(right).override_failure_message("오른쪽 끝이 왼쪽 끝보다 늦게").is_greater(left)
	assert_float(dirs[d.rockets - 1]).is_greater(dirs[0])  # 왼쪽(−168°) → 오른쪽(−12°)
	var fin_min := INF
	var fin_max := -INF
	for i in range(d.rockets, at.size()):
		fin_min = minf(fin_min, at[i])
		fin_max = maxf(fin_max, at[i])
	assert_float(fin_max - fin_min).override_failure_message("한꺼번에").is_less_equal(d.finale_spread * 2.0 + 0.001)


func test_every_rocket_is_individual_and_flies_outward() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	var n: int = d.rockets + d.finale
	var lens := {}
	var hzs := {}
	var ats := {}
	for i in n:
		lens[snappedf(r["len"][i], 0.001)] = true
		hzs[snappedf(r["hz"][i], 0.001)] = true
		ats[snappedf(r["at"][i], 0.0001)] = true
		var p0 := RocketFanPlan.pos(d, r, i, 0.0, SIZE)
		var p1 := RocketFanPlan.pos(d, r, i, 0.3, SIZE)
		assert_float(p0.distance_to(d.origin * SIZE)).is_less(1.0)
		assert_float(p1.distance_to(p0)).is_greater(100.0)
	assert_int(lens.size()).is_greater(n * 9 / 10)
	assert_int(hzs.size()).is_greater(n * 9 / 10)
	assert_int(ats.size()).is_greater(d.rockets * 9 / 10)


func test_rockets_vanish_after_flying_and_smoke_clearing() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	for i in 5:
		assert_float(RocketFanPlan.life(d, r, i)).is_greater(d.reach_w / d.speed)
