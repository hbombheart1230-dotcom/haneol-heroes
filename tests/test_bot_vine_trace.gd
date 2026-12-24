extends GdUnitTestSuite
## 손 봇 10판 (BotVineTrace, 12-23): 묵포공 덩굴 긋기 규칙의 순수 시험과, 같은 규칙으로 걷는 점 하나를 굴려 보는 시험.
## 점 굴리기는 게임이 아니다 (걸음은 곧장 제 빠르기, 방해 없음): 규칙이 '창 안에 거의 다 긋는지'만 본다. 칠하기는 게임과 같은 셈 (걸음 50px 안의 마디).

const DT := 1.0 / 60.0
const WIDTH := 50.0


## 물결 한 줄 (마디 24px, 길이 약 len).
func _path(length: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var x := 0.0
	var at := Vector2(0, 0)
	while out.size() * 24.0 < length:
		var nx := Vector2(x, sin(x / 90.0) * 110.0)
		if out.is_empty() or nx.distance_to(at) >= 24.0:
			out.append(nx)
			at = nx
		x += 2.0
	return out


## [찬 몫, 걸린 초]: 걸음 speed, 방향 오차 err도, 가장 길게 secs초.
func _roll(cells: PackedVector2Array, speed: float, err: float, secs: float, seed_n: int) -> Array:
	BotRng.game_seed = seed_n
	BotVineTrace.reset()
	var inked: Array = []
	inked.resize(cells.size())
	inked.fill(false)
	var pos := cells[0] + Vector2(-90, 100)
	BotVineTrace.begin(pos, cells, 1)
	var aim := Vector2.ZERO
	var aim_at := -INF
	var aims := 0
	var t := 0.0
	while t < secs:
		var goal := BotVineTrace.goal_of(pos, cells, inked)
		if goal == Vector2.INF:
			break
		if t >= aim_at:
			aim_at = t + BotVineTrace.STEER
			aims += 1
			aim = BotVineTrace.steer(goal - pos, BotRng.f(&"vine_aim", [1, aims]), err)
		var to := pos + aim * speed * DT
		for i in cells.size():
			if not inked[i] and Geometry2D.get_closest_point_to_segment(cells[i], pos, to).distance_to(cells[i]) <= WIDTH:
				inked[i] = true
		pos = to
		t += DT
		if float(inked.count(true)) / cells.size() >= 0.94:
			break
	return [float(inked.count(true)) / cells.size(), t]


func test_starts_at_the_nearer_end() -> void:
	var cells := PackedVector2Array([Vector2(0, 0), Vector2(24, 0), Vector2(48, 0)])
	assert_int(BotVineTrace.start_dir(Vector2(-10, 5), cells)).is_equal(1)
	assert_int(BotVineTrace.start_dir(Vector2(60, 5), cells)).is_equal(-1)


func test_passed_and_nearest_open() -> void:
	var cells := PackedVector2Array([Vector2(0, 0), Vector2(24, 0), Vector2(48, 0)])
	assert_bool(BotVineTrace.passed(Vector2(20, 70), cells, 0, 1)).is_true()
	assert_bool(BotVineTrace.passed(Vector2(5, 70), cells, 0, 1)).is_false()
	assert_bool(BotVineTrace.passed(Vector2(48, 0), cells, 2, 1)).is_false()
	assert_int(BotVineTrace.nearest_open(Vector2(0, 0), cells, [true, false, false])).is_equal(1)
	assert_int(BotVineTrace.nearest_open(Vector2(0, 0), cells, [true, true, true])).is_equal(-1)
	assert_bool(BotVineTrace.off_line(Vector2(24, 60), cells)).is_true()
	assert_bool(BotVineTrace.off_line(Vector2(24, 40), cells)).is_false()


func test_steer_error_stays_inside_the_hand_error() -> void:
	assert_vector(BotVineTrace.steer(Vector2(10, 0), 0.5, 20.0)).is_equal_approx(Vector2.RIGHT, Vector2(0.001, 0.001))
	assert_float(absf(rad_to_deg(BotVineTrace.steer(Vector2(10, 0), 1.0, 20.0).angle()))).is_equal_approx(20.0, 0.01)
	assert_vector(BotVineTrace.steer(Vector2.ZERO, 0.3, 20.0)).is_equal(Vector2.ZERO)


## 보통 창 (1500px, 7.5초에서 알아보는 0.75초를 뺀 6.7초): 잘하는 손(10도)·사람 손(20도)은 사임당 걸음(356, 가장 느린 0.85배)으로 창 안에 거의 다 긋는다.
## 못하는 손(35도)은 더 걸리지만 끝내 긋는다 (창 안이라는 보장은 없음 — 그것이 그 손의 한계).
func test_point_traces_the_vine_within_the_window() -> void:
	var cells := _path(1500.0)
	for seed_n in [11, 18, 25, 32]:
		for err: float in [10.0, 20.0]:
			var got := _roll(cells, 356.0 * BotVineTrace.SLOW, err, 6.7, seed_n)
			assert_float(float(got[0])).override_failure_message("오차 %s 씨앗 %s: 찬 몫 %s, %s초" % [err, seed_n, got[0], got[1]]).is_greater_equal(0.94)
		var slow := _roll(cells, 356.0 * BotVineTrace.SLOW, 35.0, 12.0, seed_n)
		assert_float(float(slow[0])).override_failure_message("오차 35 씨앗 %s: 찬 몫 %s" % [seed_n, slow[0]]).is_greater_equal(0.94)


func test_version_counts_the_vine() -> void:
	assert_int(BotFloorSee.VER).is_equal(111 if BotFloorSee.ON else 11)
