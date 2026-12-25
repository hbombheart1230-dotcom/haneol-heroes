extends GdUnitTestSuite
## 기술 효과 속에서도 적이 보이게 (2026-12-03 사용자 OK): 피해 숫자는 빨리 머리 위로, 범위 고리는 빨리 끝까지 퍼진 뒤 옅어짐
## (예고 고리만 천천히), 모든 적에 얇은 먹 윤곽. cover_probe로 잰 덮는 시간: 사임당 화폭 0.29~0.53 → 0~0.09초.


func test_numbers_rise_fast_and_stay_up() -> void:
	var im := Feedback.feel_data().impact_data()
	assert_float(im.number_rise_time).is_between(0.05, 0.25)
	var f := {"t": im.number_rise_time, "rt": im.number_rise_time, "dur": im.number_time}
	assert_float(FxLayer.rise_k(f, im)).is_equal_approx(1.0, 0.001)  # 다 올라감
	f["t"] = 0.0  # 타가 쌓여 수명만 다시 (떠오름 rt는 그대로)
	assert_float(FxLayer.rise_k(f, im)).is_equal_approx(1.0, 0.001)
	var label := {"t": 0.1, "dur": 1.0}  # 글자(rt 없음)는 예전처럼 사는 내내 천천히
	assert_float(FxLayer.rise_k(label, im)).is_equal_approx(0.1, 0.001)


func test_stacking_number_keeps_its_height() -> void:
	var l: FxLayer = auto_free(FxLayer.new())
	l.add_number(Vector2.ZERO, 5)
	l._process(0.2)
	l.stack_key = 7
	var f: Dictionary = l._fx[0]
	f["key"] = 7
	assert_bool(l._stack(7, 5)).is_true()
	assert_float(float(f["t"])).is_equal(0.0)
	assert_float(float(f["rt"])).is_greater_equal(0.2)


func test_rings_spread_fast_but_countdown_rings_stay_slow() -> void:
	var feel := Feedback.feel_data()
	assert_object(feel.fx_ring_art).is_not_null()
	assert_float(feel.fx_ring_grow).is_between(0.05, 0.2)
	assert_float(feel.fx_ring_outline_scale).is_less(1.06)  # 가는 고리 바깥에 두 번째 먹 고리가 생기지 않게
	var src := FileAccess.get_file_as_string("res://scripts/heroes/sejong/meteor_skill.gd")
	assert_bool(src.contains("Color(fx_color, 0.4), true)")).is_false()  # 유성 떨어질 자리의 흰 고리는 31에서 뺌 (내려오는 별이 알린다)
