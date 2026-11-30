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


## 걷다가 손가락을 가운데로 되돌려 잠깐(0.3초) 멈춘 뒤 튕기면: 걷던 기억은 끊겼으니 쉬운 기준으로 내닫는다 (독립 검토 지적).
func test_rest_after_walking_then_flick_dashes() -> void:
	var t := _make_input()
	t.touch_down(0, Vector2(300, 600), 0.0)
	var x := 300.0
	var time := 0.0
	for i in 20:  # 오른쪽으로 천천히 최고 속도까지
		x += 6.0
		time += 0.016
		t.touch_move(0, Vector2(x, 600), time)
	for i in 10:  # 가운데(앵커 쪽)로 천천히 되돌림
		x -= 5.0
		time += 0.016
		t.touch_move(0, Vector2(x, 600), time)
	time += 0.3  # 멈춤
	t.touch_move(0, Vector2(x, 600), time)
	var dashed := false
	for i in 8:  # 1200px/s 튕김
		x += 20.0
		time += 0.016
		dashed = dashed or t.touch_move(0, Vector2(x, 600), time) != Vector2.ZERO
	assert_bool(dashed).is_true()


## 기존 연속 내닫기(꺾어 다시 튕기기)도 새 값에서 그대로.
func test_chain_flick_still_works_with_data() -> void:
	var t := _make_input()
	t.touch_down(0, Vector2(300, 600), 0.0)
	var x := 300.0
	var time := 0.2
	var first := false
	for i in 6:
		x += 20.0
		time += 0.016
		first = first or t.touch_move(0, Vector2(x, 600), time) != Vector2.ZERO
	assert_bool(first).is_true()
	var y := 600.0
	var second := false
	for i in 6:  # 직각으로 꺾어 바로 다시 (연속 기준)
		y -= 12.0
		time += 0.016
		second = second or t.touch_move(0, Vector2(x, y), time) != Vector2.ZERO
	assert_bool(second).is_true()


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
	# 사용자 결정: 이동은 F2(351·305·339·339)에서 안 A +12% (393·342·380, 사임당은 걷는 영웅이라 +5% 356, 2026-11-30),
	# 평타 직후 탭 기억 영웅별 (0.3·0.75·0.45·0.65)
	var want := {"yi_sun_sin": [393.0, 0.3], "gwanggaeto": [342.0, 0.75], "sejong": [380.0, 0.45], "shin_saimdang": [356.0, 0.65]}
	for id in want:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.move_speed).override_failure_message(id).is_equal(want[id][0])
		assert_float(h.kit.tap_buffer).override_failure_message(id).is_equal_approx(want[id][1], 0.0001)
	assert_float((load("res://data/enemies/feel/boss_chase_dash.tres") as ChaseDashData).cooldown).is_equal(2.8)
