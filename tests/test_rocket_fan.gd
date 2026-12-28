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
	for k: String in ["rockets", "finale", "finale_u", "finale_spread", "origin", "fan_from_deg", "fan_to_deg", "speed", "reach_w", "wobble", "wobble_hz", "crooked_share", "crooked_deg", "jitter_deg", "rocket_len", "rocket_width", "rocket_tex", "shaft_color", "tube_color", "flame_tex", "flame_color", "flame_size", "soot_tex", "soot_color", "soot_size", "soot_life", "tip_color", "burst_smoke_color", "smoke_rows", "smoke_thin", "smoke_low", "smoke_tex", "smoke_color", "smoke_life", "smoke_width", "smoke_points", "smoke_drift", "origin_spread", "aim_r", "finale_from_deg", "finale_to_deg", "burst_y", "finale_burst_y", "burst_life", "burst_size", "burst_smoke_size", "flame_life", "burst_edge", "fire_radius", "fire_colors", "shake", "seed_value"]:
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
		assert_float(absf(p0.x - d.origin.x * SIZE.x)).is_less_equal(d.origin_spread * SIZE.x + 1.0)  # 떠나는 자리는 아래 폭 안에서 흩어짐
		assert_float(p1.distance_to(p0)).is_greater(100.0)
	assert_int(lens.size()).is_greater(n * 9 / 10)
	assert_int(hzs.size()).is_greater(n * 9 / 10)
	assert_int(ats.size()).is_greater(d.rockets * 9 / 10)


func test_rockets_vanish_after_bursting_and_smoke_clearing() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	for i in 5:
		assert_float(RocketFanPlan.life(d, r, i, SIZE)).is_greater(RocketFanPlan.end_tau(d, r, i, SIZE) + d.burst_life)


func test_judgement_time_matches_the_rocket_head_and_old_circles_are_gone() -> void:
	var d := _d()
	# 판정 부채가 멀수록 늦어지는 시간 = 주화가 그 거리를 나는 시간 (머리가 닿을 때 쓰러짐)
	assert_float(_fan().spread * d.speed).override_failure_message("주화 빠르기와 판정 spread").is_between(0.95, 1.05)
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 원 넷 바닥 번짐 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음


func test_rockets_burst_at_the_enemy_height_and_the_finale_in_a_row() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	var ys := []
	for i in range(d.rockets, d.rockets + d.finale):
		var te := RocketFanPlan.end_tau(d, r, i, SIZE)
		var p := RocketFanPlan.pos(d, r, i, te, SIZE)
		ys.append(p.y / SIZE.y)
	ys.sort()
	assert_float(ys[ys.size() / 2]).override_failure_message("마지막 서른 발은 위쪽 한 줄에서 터짐").is_between(d.finale_burst_y - 0.1, d.finale_burst_y + 0.3)
	for i in 5:
		assert_float(RocketFanPlan.end_tau(d, r, i, SIZE)).is_less_equal(d.reach_w / d.speed + 0.001)


## 불 밑 그을음은 적 몸 아래 층에 그린다: 그 층이 켜져 있고 그림이 있어야 보인다. 그을음은 불꽃보다 오래 남는다.
func test_soot_has_its_layer_under_the_bodies() -> void:
	var d := _d()
	assert_bool(EVENT.show.body_under).is_true()
	assert_object(d.soot_tex).is_not_null()
	assert_float(d.soot_life).is_greater(d.flame_life)


## 마지막에 닿은 주화의 그을음까지 다 걷힌 뒤 장면이 끝난다 (툭 사라지지 않게), 긴 화면에서도.
func test_soot_clears_before_the_scene_ends() -> void:
	var d := _d()
	var r := RocketFanPlan.rockets(d, _fan())
	for size: Vector2 in [SIZE, Vector2(660, 1467)]:
		for i in d.rockets + d.finale:
			var gone: float = r["at"][i] + RocketFanPlan.end_tau(d, r, i, size) + d.soot_life
			assert_float(gone).override_failure_message("%d번 그을음이 %.2f에 걷힘" % [i, gone]).is_less_equal(d.after)
