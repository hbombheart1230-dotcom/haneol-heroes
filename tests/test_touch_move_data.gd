extends GdUnitTestSuite
## F2 이동 답답함: TouchMoveData (조금만 밀어도 빨리, 방향 전환 쉽게, 걷는 중 방향 전환은 내닫기로 새지 않음).

const DATA := "res://data/input/touch_move.tres"


func _make_input() -> TouchMoveInput:
	var t := TouchMoveInput.new()
	t.apply(load(DATA))
	return t


func test_small_push_is_near_top_speed() -> void:
	var t := _make_input()
	t.touch_down(0, Vector2(300, 600), 0.0)
	t.touch_move(0, Vector2(330, 600), 0.2)  # 30px
	assert_float(t.get_move_vector().length()).is_greater(0.6)
	t.touch_move(0, Vector2(352, 600), 0.4)  # 52px
	assert_float(t.get_move_vector().length()).is_equal_approx(1.0, 0.001)


func test_disabled_keeps_old_values() -> void:
	var d := (load(DATA) as TouchMoveData).duplicate() as TouchMoveData
	d.enabled = false
	var t := TouchMoveInput.new()
	t.apply(d)
	assert_float(t.full_speed_radius).is_equal(90.0)
	assert_float(t.curve_exponent).is_equal(1.0)


## 오른쪽으로 최고 속도로 걷다가 손가락을 잠깐 멈춘 뒤 보통 손 빠르기(800px/s)로 왼쪽으로 틀면: 예전엔 내닫기, 이제는 걷기.
func test_walking_turn_at_hand_speed_is_not_a_dash() -> void:
	for use_data in [false, true]:
		var t := _make_input() if use_data else TouchMoveInput.new()
		t.touch_down(0, Vector2(300, 600), 0.0)
		var x := 300.0
		var time := 0.0
		for i in 20:  # 오른쪽으로 120px 천천히 밀고 (375px/s: 그 자체는 내닫기가 아닌 걷기)
			x += 6.0
			time += 0.016
			t.touch_move(0, Vector2(x, 600), time)
		time += 0.25  # 잠깐 멈춤 (걷는 중)
		t.touch_move(0, Vector2(x, 600), time)
		var dashed := false
		assert_float(t.get_move_vector().x).is_greater(0.9)  # 오른쪽으로 최고 속도로 걷는 중
		for i in 12:  # 왼쪽으로 800px/s
			x -= 12.8
			time += 0.016
			dashed = dashed or t.touch_move(0, Vector2(x, 600), time) != Vector2.ZERO
		assert_bool(dashed).override_failure_message("data %s" % use_data).is_equal(not use_data)
		if use_data:
			assert_float(t.get_move_vector().x).is_less(0.0)  # 이미 왼쪽으로 걷는다


func test_flick_from_rest_still_dashes() -> void:
	var t := _make_input()
	t.touch_down(0, Vector2(300, 600), 0.0)
	var dashed := false
	var x := 300.0
	var time := 0.3
	for i in 8:  # 처음 닿고 바로 빠르게 튕김 (1200px/s)
		x += 20.0
		time += 0.016
		dashed = dashed or t.touch_move(0, Vector2(x, 600), time) != Vector2.ZERO
	assert_bool(dashed).is_true()


func test_heroes_move_faster_and_tap_buffer_covers_hand_gap() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.move_speed).override_failure_message(id).is_greater_equal(300.0)
		assert_float(h.kit.tap_buffer).override_failure_message(id).is_greater_equal(0.3)
	assert_float((load("res://data/enemies/feel/boss_chase_dash.tres") as ChaseDashData).cooldown).is_equal(2.8)
