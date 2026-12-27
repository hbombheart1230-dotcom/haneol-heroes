extends GdUnitTestSuite
## 요동 화살 비 (33): 차례 띠가 화면을 위 → 아래로 빈틈없이 나눔, 차례가 닿는 때는 판정 획과 같고 차례로 늘어남, 화살 한 발씩 다른 때·각도·길이·떨어지는 시간, 뒤 차례일수록 빽빽.

const EVENT := preload("res://data/stages/setpieces/yodong_sukgun.tres")
const SIZE := Vector2(660, 1174)


func _scene() -> ArrowRainSceneData:
	return EVENT.show.scene as ArrowRainSceneData


func test_data_is_consistent() -> void:
	var d := _scene()
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, 1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_array(d.warm_textures()).is_not_empty()
	for k: String in ["volleys", "margin", "jitter", "fall_time", "fall_height", "lean_deg", "arrow_len", "arrow_width", "arrow_tex", "shaft_color", "head_color", "head_len", "stuck_life", "wobble", "shade_tex", "shade_color", "shade_lead", "puff_color", "puff_size", "puff_life", "hero_clear", "shake", "seed_value"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()
	assert_float(d.stuck_life).is_less_equal(0.5)  # 꽂힌 화살은 0.5초 안에 옅어짐
	for i in range(1, d.volleys.size()):
		assert_int(d.volleys[i]).override_failure_message("뒤 차례일수록 빽빽").is_greater(d.volleys[i - 1])


func test_bands_tile_the_screen_and_volleys_land_in_order_with_the_stroke() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	var last_hi := -d.margin
	var last_u := -INF
	for k in d.volleys.size():
		var b := ArrowRainPlan.band(d, k)
		assert_float(b.x).is_equal_approx(last_hi, 0.0001)
		last_hi = b.y
		var u := ArrowRainPlan.volley_u(d, s, k, SIZE)
		assert_float(u).override_failure_message("차례 %d: 앞 차례보다 늦게" % k).is_greater(last_u)
		assert_float(u).is_between(s.from_u, s.to_u)
		last_u = u
	assert_float(last_hi).is_equal_approx(1.0 + d.margin, 0.0001)
	assert_float(EVENT.warn_time + s.from_u).override_failure_message("첫 차례는 예고 안에서").is_greater(0.0)


func test_every_arrow_has_its_own_time_angle_length_and_stays_in_its_band() -> void:
	var d := _scene()
	var a := ArrowRainPlan.arrows(d)
	var total := 0
	for n in d.volleys:
		total += n
	assert_int((a["land"] as PackedVector2Array).size()).is_equal(total)
	var falls := {}
	var leans := {}
	for i in total:
		falls[snappedf(a["fall"][i], 0.0001)] = true
		leans[snappedf(a["lean"][i], 0.0001)] = true
		var b := ArrowRainPlan.band(d, a["volley"][i])
		assert_float((a["land"][i] as Vector2).y).is_between(b.x, b.y)
		assert_float(a["length"][i]).is_between(d.arrow_len.x, d.arrow_len.y)
	assert_int(falls.size()).is_greater(total * 9 / 10)
	assert_int(leans.size()).is_greater(total * 9 / 10)
