extends GdUnitTestSuite
## 칼끝 띠: 타 사이에 칼끝이 크게 튀면 옛 띠를 잇지 않는다 (12-28, 가는 철사처럼 꺾인 선). 틀 수가 아니라 속도로 잰다.

const LIM := 8400.0


func test_small_steps_keep_the_trail() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(40, 30), 1.0 / 60.0, LIM)).is_false()


func test_a_big_jump_cuts_the_trail() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(150, 0), 1.0 / 60.0, LIM)).is_true()


func test_zero_never_cuts() -> void:
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(900, 0), 1.0 / 60.0, 0.0)).is_false()
	assert_bool(BladeTrailFx.jumped(Vector2.ZERO, Vector2(900, 0), 0.0, LIM)).is_false()


## 같은 움직임을 fps로 잘라 돌린다: 끊긴 틀 수.
func _cuts(path: Array, fps: float) -> int:
	var n := 0
	var dt := 1.0 / fps
	var prev: Vector2 = path[0][1]
	var prev_t: float = path[0][0]
	var t := prev_t
	var end: float = path[-1][0]
	while t < end:
		t += dt
		var p := _at(path, t)
		if BladeTrailFx.jumped(prev, p, t - prev_t, LIM):
			n += 1
		prev = p
		prev_t = t
	return n


## [시각, 자리] 점들 사이를 곧게 잇는다 (한 점 쌍이 같은 시각이면 순간이동: 아주 짧은 틀로 친다).
func _at(path: Array, t: float) -> Vector2:
	for i in range(path.size() - 1):
		var t0: float = path[i][0]
		var t1: float = path[i + 1][0]
		if t >= t0 and t <= t1:
			return (path[i][1] as Vector2).lerp(path[i + 1][1], (t - t0) / maxf(t1 - t0, 0.0001))
	return path[-1][1]


func test_a_normal_swing_never_cuts_at_60_or_30() -> void:
	var swing := [[0.0, Vector2(0, 0)], [0.2, Vector2(300, 0)], [0.4, Vector2(300, 300)]]  # 초속 1500
	assert_int(_cuts(swing, 60.0)).is_equal(0)
	assert_int(_cuts(swing, 30.0)).is_equal(0)


func test_a_snap_between_attacks_cuts_the_same_at_60_and_30() -> void:
	var snap := [[0.0, Vector2(0, 0)], [0.1, Vector2(100, 0)], [0.101, Vector2(400, 0)], [0.2, Vector2(500, 0)]]  # 3 ms에 300px
	assert_int(_cuts(snap, 60.0)).is_equal(_cuts(snap, 30.0))
	assert_int(_cuts(snap, 60.0)).is_greater(0)


func test_default_data_speed_matches_140px_per_60fps_step() -> void:
	assert_float(BladeTrailData.new().max_speed).is_equal(8400.0)
