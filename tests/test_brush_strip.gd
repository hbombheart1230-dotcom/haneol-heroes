extends GdUnitTestSuite
## 붓 띠 공용 조각 (BrushStrip, 12-20 붓 획 합치기): 예전 사본들과 같은 점·uv·색·삼각형 차례, 칠함 곡선 합침이 같은 값.


func test_pairs_make_the_old_strip_indices() -> void:
	var s := BrushStrip.new()
	for i in 4:
		s.pair(Vector2(i, 0), Vector2(i, 1), i / 3.0, Color.RED, Color.BLUE)
	assert_int(s.pair_count()).is_equal(4)
	assert_int(s.points.size()).is_equal(8)
	# 예전 사본: k = i * 2 마다 [k - 2, k - 1, k, k - 1, k + 1, k]
	var want := PackedInt32Array()
	for i in range(1, 4):
		var k := i * 2
		want.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	assert_array(Array(s.indices)).is_equal(Array(want))
	assert_vector(s.uvs[2]).is_equal(Vector2(1.0 / 3.0, 0.0))
	assert_vector(s.uvs[3]).is_equal(Vector2(1.0 / 3.0, 1.0))
	assert_that(s.colors[0]).is_equal(Color.RED)
	assert_that(s.colors[1]).is_equal(Color.BLUE)


func test_cut_starts_a_new_strip_in_the_same_batch() -> void:
	var s := BrushStrip.new()
	s.pair(Vector2.ZERO, Vector2.ONE, 0.0, Color.WHITE, Color.WHITE)
	s.pair(Vector2.RIGHT, Vector2.ONE, 1.0, Color.WHITE, Color.WHITE)
	s.cut()
	s.pair(Vector2.ZERO, Vector2.ONE, 0.0, Color.WHITE, Color.WHITE)
	s.pair(Vector2.RIGHT, Vector2.ONE, 1.0, Color.WHITE, Color.WHITE)
	assert_array(Array(s.indices)).is_equal([0, 1, 2, 1, 3, 2, 4, 5, 6, 5, 7, 6])


func test_clear_resets_pairs() -> void:
	var s := BrushStrip.new()
	s.pair(Vector2.ZERO, Vector2.ONE, 0.0, Color.WHITE, Color.WHITE)
	s.clear()
	s.pair(Vector2.ZERO, Vector2.ONE, 0.0, Color.WHITE, Color.WHITE)
	assert_int(s.indices.size()).is_equal(0)
	assert_int(s.pair_count()).is_equal(1)


func test_reveal_curve_copies_match_stroke_reveal() -> void:
	var look := AllyLookData.new()
	look.reveal_delay = 0.05
	look.reveal_time = 0.3
	for i in 41:
		var t := i * 0.01
		var k := clampf((t - look.reveal_delay) / maxf(look.reveal_time, 0.001), 0.0, 1.0)
		assert_float(AllyLook.reveal_of(t, look)).is_equal(1.0 - pow(1.0 - k, 2.0))
		var q := clampf(t / 0.3, 0.0, 1.0)
		assert_float(StrokeReveal.ease_out(q)).is_equal(1.0 - pow(1.0 - q, 2.0))
		assert_float(StrokeReveal.progress(t, 0.3)).is_equal(1.0 - pow(1.0 - q, 2.0))


func test_dry_sets_reveal_and_erode() -> void:
	var n := Node2D.new()
	StrokeReveal.attach(n)
	if n.material == null:  # 측정 도구가 꺼 둔 경우
		n.free()
		return
	StrokeReveal.dry(n, 0.15, 0.3)
	var m := n.material as ShaderMaterial
	assert_float(float(m.get_shader_parameter("reveal"))).is_equal(1.0)
	assert_float(float(m.get_shader_parameter("erode"))).is_equal_approx(0.5, 0.0001)
	StrokeReveal.dry(n, -1.0, 0.3)
	assert_float(float(m.get_shader_parameter("erode"))).is_equal(0.0)
	n.free()
