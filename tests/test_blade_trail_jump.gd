extends GdUnitTestSuite
## 칼끝 띠: 타 사이에 칼끝이 크게 튀면 옛 띠를 잇지 않는다 (12-28, 가는 철사처럼 꺾인 선).


func test_small_steps_keep_the_trail() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(40, 30), 140.0)).is_false()


func test_a_big_jump_cuts_the_trail() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(150, 0), 140.0)).is_true()


func test_zero_never_cuts() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(900, 0), 0.0)).is_false()


func test_default_data_has_a_limit_above_the_swing_step() -> void:
	var d := BladeTrailData.new()
	assert_float(d.max_jump).is_greater(d.min_step * 10.0)
