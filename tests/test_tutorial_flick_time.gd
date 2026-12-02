extends GdUnitTestSuite
## 조작 안내 시험 도우미(TutorialDriver)의 튕김은 실제 시각이 아니라 정한 간격으로 입력 시각을 붙인다.
## 이유: 튕김 판정(TouchMoveInput)은 입력에 붙은 시각으로 빠르기를 잰다 (최근 0.1초 안의 거리, 처음 700px/초).
## 느린 PC에서 프레임이 길어지면 같은 동작이 느린 손가락이 되어 내닫기가 안 나가 사임당 안내 시험이 가끔 실패했다 (2026-12-02).

const FROM := Vector2(360, 576)


func _flick(times: Array) -> Vector2:
	var inp := TouchMoveInput.new()
	inp.touch_down(0, FROM, times[0])
	inp.touch_move(0, FROM + Vector2.LEFT * 60.0, times[1])
	var dir := inp.touch_move(0, FROM + Vector2.LEFT * 140.0, times[2])
	if dir == Vector2.ZERO:
		dir = inp.touch_up(0, FROM + Vector2.LEFT * 140.0, times[2])
	return dir


func test_the_same_swipe_is_not_a_flick_when_frames_are_slow() -> void:
	# 프레임 하나가 0.25초 (아주 느린 PC): 같은 140px이 느린 손가락으로 읽힌다 → 내닫기 없음
	assert_vector(_flick([10.0, 10.25, 10.5])).is_equal(Vector2.ZERO)


func test_driver_timestamps_make_it_a_flick_whatever_the_frame_time() -> void:
	var step := TutorialDriver.FLICK_STEP
	var d := _flick([10.0, 10.0 + step, 10.0 + step * 2.0])
	assert_float(d.x).is_less(0.0)  # 왼쪽으로 내닫기
