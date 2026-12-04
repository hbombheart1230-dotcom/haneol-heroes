extends GdUnitTestSuite
## 주머니 검사 가볍게 (적마다 매 틱 불림, 15 c1 프로파일 12-04): 칸 지도는 걸을 곳을 새로 넣거나 막는 원이 바뀔 때만 다시 만들고,
## 가림 검사(clear_line)는 선분 둘레 네모 밖 원을 건너뛴다. 답은 전과 같다.

const HANSAN := "res://data/stages/hansan_1592.tres"


func _guard(st: StageTheme) -> Array:
	var obs: Obstacles = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.walk_area = st.walk_area
	sp.pockets.obstacles = obs
	return [sp, obs]


func test_field_is_reused_until_walk_area_or_obstacles_change() -> void:
	var st := load(HANSAN) as StageTheme
	var g := _guard(st)
	var sp: EnemySpawner = g[0]
	var obs: Obstacles = g[1]
	var f := sp.pockets.field()
	assert_object(f).is_not_null()
	assert_object(sp.pockets.field()).is_same(f)
	sp.walk_area = st.walk_area  # 같은 값이라도 새로 넣으면 다시 만든다 (구역 넘기)
	var f2 := sp.pockets.field()
	assert_object(f2).is_not_same(f)
	assert_object(sp.pockets.field()).is_same(f2)
	obs.add_circle(Vector3(0, 0, 40))
	assert_object(sp.pockets.field()).is_not_same(f2)


## 건너뛰기가 답을 바꾸지 않는다: 원을 모두 견주는 셈과 무작위 선분 2000개가 같다.
func test_clear_line_matches_checking_every_circle() -> void:
	var st := load(HANSAN) as StageTheme
	var g := _guard(st)
	var sp: EnemySpawner = g[0]
	var obs: Obstacles = g[1]
	var k := Enemy.ai_data().shot_cover_frac
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var blocked := 0
	for i in 2000:
		var a := Vector2(rng.randf_range(-900, 900), rng.randf_range(-1400, 1400))
		var b := a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 900)
		var want := true
		for c in obs.circles:
			var o := Vector2(c.x, c.y)
			if Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < c.z * k:
				want = false
		blocked += int(not want)
		assert_bool(sp.pockets.clear_line(a, b)).is_equal(want)
	assert_int(blocked).is_greater(100)  # 가린 선도 충분히 견줬다


## 60틀에서는 0.1초(6틱)에 한 번만 검사하고, 처음 차례는 자리에 따라 어긋난다. 사이 시간은 모아서 넘긴다.
func test_pocket_check_runs_every_tenth_second_staggered() -> void:
	var ai := Enemy.ai_data()
	var firsts := {}
	for x in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		var u := EnemyUnstick.new()
		var due := []
		var total := 0.0
		for f in 60:
			if u._pocket_due(Vector2(x, 0), 1.0 / 60.0, ai):
				due.append(f)
				total += u._take_pocket_dt()
		assert_int(due.size()).is_between(9, 11)
		for i in range(1, due.size()):
			assert_int(due[i] - due[i - 1]).is_equal(6)
		assert_float(total + u._pocket_dt).is_equal_approx(1.0, 0.0001)  # 시간은 하나도 버리지 않는다
		firsts[due[0]] = true
	assert_int(firsts.size()).is_greater(1)  # 적마다 다른 틱에
