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
	assert_float(d.hold_time + d.fade_time + d.delay + d.stamp_time).is_less(3.9)  # 마지막 우두머리 처치 연출(finale_time 3.9, tres) 안에 끝


func test_play_without_feedback_is_noop() -> void:
	assert_object(FinaleStamp.play(null)).is_null()


## 마지막 우두머리 연출은 예전(코드 기본값 2.6초)의 약 1.5배 — 값은 네 우두머리 tres에서 읽힌다.
func test_final_finale_longer() -> void:
	var base := BossFeelData.new()
	for p in ["boss_general", "cc_frog", "jurchen_chieftain", "waegun_commander"]:
		var f := (load("res://data/enemies/%s.tres" % p) as EnemyData).boss_feel
		assert_float(f.finale_time).override_failure_message(p).is_equal_approx(base.finale_time * 1.5, 0.01)
		assert_float(f.finale_zoom_hold).override_failure_message(p).is_equal_approx(base.finale_zoom_hold * 1.5, 0.01)
	var st := load("res://data/ui/finale_stamp.tres") as FinaleStampData
	assert_float(st.hold_time).is_equal_approx(FinaleStampData.new().hold_time * 1.5, 0.01)
