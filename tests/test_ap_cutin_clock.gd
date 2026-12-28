extends GdUnitTestSuite
## 자동 조작의 컷인 간격은 판 시계로 (ApCutinClock, 12-26).


func before_test() -> void:
	ApCutinClock._put = ApCutinClock.NEVER
	ApCutinClock._at = ApCutinClock.NEVER


## 실제 시각이 얼마나 흘렀든 판 시계로 8초가 지나야 다시 나온다.
func test_gap_follows_the_game_clock() -> void:
	assert_int(ApCutinClock.next(ApCutinClock.NEVER, 10000, 500, 8.0)).is_equal(ApCutinClock.NEVER)
	var last := ApCutinClock.next(501, 10016, 502, 8.0)  # 501에 컷인이 나왔다
	assert_bool(SkillCutin.can_play(503, last, 8.0)).is_false()
	last = ApCutinClock.next(last, 17000, 99000, 8.0)  # 판 7초, 실제 98초
	assert_bool(SkillCutin.can_play(99001, last, 8.0)).is_false()
	last = ApCutinClock.next(last, 18020, 99002, 8.0)  # 판 8초
	assert_bool(SkillCutin.can_play(99003, last, 8.0)).is_true()


func test_new_game_starts_empty() -> void:
	var last := ApCutinClock.next(501, 10016, 502, 8.0)
	assert_int(last).is_equal(502)
	assert_int(ApCutinClock.next(ApCutinClock.NEVER, 10032, 503, 8.0)).is_equal(ApCutinClock.NEVER)


## 앞 판 끝에 간격이 다 지난 채 시계가 처음부터 다시 가는 다음 판: 막히지 않는다.
func test_clock_restart_does_not_block() -> void:
	var last := ApCutinClock.next(501, 50000, 502, 8.0)
	last = ApCutinClock.next(last, 59000, 600, 8.0)
	assert_int(last).is_equal(ApCutinClock.NEVER)
	assert_int(ApCutinClock.next(ApCutinClock.NEVER, 10000, 700, 8.0)).is_equal(ApCutinClock.NEVER)
