extends GdUnitTestSuite
## 우두머리 격파 '승리' 찍힘 (FinaleStamp): 시간표 계산, 한국어 글자, 붉은색 아님, 창 없으면 아무 일도 안 함.


func test_stamp_timeline() -> void:
	var s: FinaleStamp = auto_free(FinaleStamp.new())
	var d := s.data
	assert_float(s.stamp_state(0.0).x).is_equal(0.0)  # 아직
	var mid := s.stamp_state(d.delay + d.stamp_time * 0.5)
	assert_float(mid.x).is_between(0.2, 0.8)
	assert_float(mid.y).is_between(1.0, d.stamp_scale)  # 크게 시작해 줄어든다
	assert_vector(s.stamp_state(d.delay + d.stamp_time + 0.1)).is_equal(Vector2(1.0, 1.0))
	assert_float(s.stamp_state(s.total_time() + 0.1).x).is_equal(0.0)


func test_stamp_text_is_korean_and_not_red() -> void:
	var d := load("res://data/ui/finale_stamp.tres") as FinaleStampData
	assert_str(d.text).is_equal("승리")
	assert_bool(d.color.r > 0.8 and d.color.g < 0.3 and d.color.b < 0.3).is_false()
	assert_float(d.hold_time + d.fade_time + d.delay + d.stamp_time).is_less(BossFeelData.new().finale_time)  # 처치 연출(finale_time) 안에 끝


func test_play_without_feedback_is_noop() -> void:
	assert_object(FinaleStamp.play(null)).is_null()
