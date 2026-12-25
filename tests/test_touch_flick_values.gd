extends GdUnitTestSuite
## 게임 값(data/input/touch_move.tres)의 내닫기 판정 (손맛 연구 12-23): 얕게 걷다 꺾기, 멈춘 손가락, 끌다 튕김, 느린 프레임, 닿음 끊김.

const DATA := preload("res://data/input/touch_move.tres")
const DT := 1.0 / 60.0

var input: TouchMoveInput
var t := 0.0
var at := Vector2.ZERO


func before_test() -> void:
	input = TouchMoveInput.new()
	input.apply(DATA)
	t = 0.0
	at = Vector2(300, 700)


func _sense(step: int) -> void:
	InputSensitivity.unpin()
	GameSettings.dash_sense = step
	InputSensitivity.apply(input)
	InputSensitivity.pin_normal()


## v px/s로 seconds초. 반환: 그 사이 내닫기가 나왔나.
func _go(v: Vector2, seconds: float) -> bool:
	var hit := false
	for i in roundi(seconds / DT):
		t += DT
		at += v * DT
		hit = input.touch_move(0, at, t) != Vector2.ZERO or hit
	return hit


## 40px만 밀어도 영웅은 85%로 걷는다: 거기서 쉬었다 보통 손 빠르기(800px/s, test_touch_move_data와 같음)로 반대로 꺾어도
## 내닫기가 아니다. 멈춘 동안 이벤트가 없어도. (12-23: 900 → 800. 한 프레임에 900px/s가 되는 손은 튕김만큼 가파르다)
func test_turn_from_a_shallow_still_push_is_not_a_dash() -> void:
	for step in [1, 2, 3, 4]:
		before_test()
		_sense(step)
		input.touch_down(0, at, t)
		assert_bool(_go(Vector2(200, 0), 0.2)).is_false()
		t += 0.35
		assert_bool(_go(Vector2(-800, 0), 0.1)).override_failure_message("감도 %d" % step).is_false()


## 걷다가 60ms에 150px (2500px/s): 앞의 느린 끌기와 섞여 100ms 평균이 1500px/s라 예전엔 놓쳤다.
func test_short_burst_after_walking_dashes() -> void:
	input.touch_down(0, at, t)
	assert_bool(_go(Vector2(150, 0), 0.5)).is_false()
	assert_bool(_go(Vector2(2500, 0), 4.0 * DT)).is_true()


## 아주 민감: 짧고 약한 튕김(0.1초에 56px)은 내닫기, 더 멀리 가도 천천히 미는 손가락(0.45초에 190px)은 걷기.
func test_very_high_tells_a_short_flick_from_a_slow_push() -> void:
	for step in [3, 4]:
		for flick in [true, false]:
			before_test()
			_sense(step)
			input.touch_down(0, at, t)
			t += 0.1
			assert_bool(_curve(Vector2(56.0 if flick else 190.0, 0), 0.1 if flick else 0.45)) \
					.override_failure_message("감도 %d" % step).is_equal(flick)


## 느린 프레임(0.1초)에 합쳐진 끌기는 멈췄다 튄 것이 아니다: 걷던 손가락(600px/s)은 그대로 걷는다.
func test_merged_drag_in_a_slow_frame_is_not_a_burst() -> void:
	_sense(3)
	input.touch_down(0, at, t)
	_go(Vector2(400, 0), 0.4)
	t += 0.1
	at += Vector2(600, 0) * 0.1
	input.frame_gap = 0.1
	assert_vector(input.touch_move(0, at, t)).is_equal(Vector2.ZERO)


## 튕기다 닿음이 30ms 끊겼다 이어지면 한 튕김. 0.1초 뒤 다시 누른 것은 새 손짓.
func test_contact_gap_inside_a_flick_is_bridged() -> void:
	for gap: float in [0.03, 0.1]:
		before_test()
		input.touch_down(0, at, t)
		assert_bool(_go(Vector2(1000, 0), 0.05)).is_false()
		assert_vector(input.touch_up(0, at, t)).is_equal(Vector2.ZERO)
		t += gap
		at += Vector2(1000, 0) * 0.03
		input.touch_down(0, at, t)
		assert_bool(input.bridged).is_equal(gap < 0.05)
		assert_bool(_go(Vector2(1000, 0), 0.034)).is_equal(gap < 0.05)


## 내닫은 뒤의 끊김이 두 번째 내닫기를 만들지 않는다 (쉬운 '다시 튕기기' 기준을 열지 않음).
func test_gap_after_a_dash_does_not_dash_twice() -> void:
	input.touch_down(0, at, t)
	assert_bool(_go(Vector2(1000, 0), 0.084)).is_true()
	input.touch_up(0, at, t)
	t += 0.03
	at += Vector2(30, 0)
	input.touch_down(0, at, t)
	assert_bool(input.bridged).is_true()
	assert_bool(_go(Vector2(900, 0), 0.05)).is_false()


## 멀리 떨어진 곳을 바로 누른 것은 잇지 않는다.
func test_far_press_is_a_new_touch() -> void:
	input.touch_down(0, at, t)
	input.touch_up(0, at, t + 0.1)
	input.touch_down(0, at + Vector2(0, 200), t + 0.12)
	assert_bool(input.bridged).is_false()


## 걷다가 짧고 가파르게 튕기면(100ms에 약 90px, 부드러운 튕김 곡선) 내닫기, 같은 자리에서 더 멀리 완만하게 꺾으면(240ms에 139px) 걷기. 아주 민감.
func test_walking_flick_is_told_from_a_walking_turn_by_how_steeply_it_speeds_up() -> void:
	for flick in [true, false]:
		before_test()
		_sense(3)
		input.touch_down(0, at, t)
		assert_bool(_go(Vector2(250, 0), 0.35)).is_false()
		t += 0.1
		assert_bool(_curve(Vector2(0, -1) * (90.0 if flick else 139.0), 0.1 if flick else 0.24)).is_equal(flick)


## 아주 민감: 내닫고 0.2초 뒤 다시 잡아 걷기 시작(0.25초에 65px)은 내닫기가 아니고, 짧은 다시 튕기기(80ms에 60px)는 내닫기.
func test_very_high_regrip_walk_is_not_a_second_dash() -> void:
	for flick in [true, false]:
		before_test()
		_sense(3)
		input.touch_down(0, at, t)
		assert_bool(_curve(Vector2(110, 0), 0.1)).is_true()
		input.touch_up(0, at, t)
		t += 0.2
		input.touch_down(0, at, t)
		assert_bool(_curve(Vector2(60 if flick else 65, 0), 0.08 if flick else 0.25)).is_equal(flick)


## 천천히 출발 → 빨라짐 → 멈춤 곡선으로 by만큼. 반환: 내닫기가 나왔나.
func _curve(by: Vector2, seconds: float) -> bool:
	var from := at
	var n := roundi(seconds / DT)
	var hit := false
	for i in range(1, n + 1):
		var u := float(i) / n
		t += DT
		at = from + by * u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
		hit = input.touch_move(0, at, t) != Vector2.ZERO or hit
	return hit
