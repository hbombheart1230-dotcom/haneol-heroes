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
