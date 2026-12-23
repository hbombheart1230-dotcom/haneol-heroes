extends GdUnitTestSuite
## 먹 획·덩어리 한 번에 그리기 (InkBatch): Ink.stroke·Ink.blob와 같은 점·같은 색을 모아 한 번에 낸다 (초충도 풀숲 그리기 호출 약 480 → 1).


func test_stroke_has_the_same_four_points_as_ink_stroke() -> void:
	var b := InkBatch.new()
	var a := Vector2(10, 20)
	var e := Vector2(10, -40)
	b.stroke(a, e, 7.0, Color.RED)
	var d := e - a
	var n := d.orthogonal().normalized() * 3.5
	var mid := a + d * 0.35
	assert_array(Array(b.points)).is_equal([a, mid + n, e, mid - n * 0.7])
	assert_int(b.indices.size()).is_equal(6)
	assert_array(Array(b.colors)).is_equal([Color.RED, Color.RED, Color.RED, Color.RED])


func test_blob_is_a_fan_of_eighteen_and_flush_clears() -> void:
	var b := InkBatch.new()
	b.blob(Vector2.ZERO, 50.0, Color.GREEN, 1.0, 0.2, 0.6)
	b.stroke(Vector2.ZERO, Vector2(0, 5), 2.0, Color.BLUE)
	assert_int(b.points.size()).is_equal(19 + 4)
	assert_int(b.indices.size()).is_equal(18 * 3 + 6)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	b.flush(host)
	assert_int(b.points.size()).is_equal(0)


func test_zero_length_stroke_is_skipped_like_ink_stroke() -> void:
	var b := InkBatch.new()
	b.stroke(Vector2(3, 3), Vector2(3, 3), 5.0, Color.WHITE)
	assert_int(b.points.size()).is_equal(0)


func test_quad_line_and_circle_match_the_draw_calls_they_replace() -> void:
	var b := InkBatch.new()
	var q := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 5), Vector2(0, 5)])
	b.quad(q, Color.RED)
	assert_array(Array(b.points)).is_equal(Array(q))  # draw_colored_polygon(네 점)과 같은 점
	b.clear()
	b.line(Vector2(0, 0), Vector2(10, 0), 2.0, Color.WHITE)  # draw_line(굵기 2): 위아래 1px
	assert_array(Array(b.points)).is_equal([Vector2(0, -1), Vector2(10, -1), Vector2(10, 1), Vector2(0, 1)])
	b.clear()
	b.circle(Vector2(5, 5), 3.0, Color.BLUE)
	assert_int(b.points.size()).is_equal(InkBatch.SEGMENTS + 1)
	for k in range(1, b.points.size()):
		assert_float(b.points[k].distance_to(Vector2(5, 5))).is_equal_approx(3.0, 0.001)
	b.circle(Vector2.ZERO, 0.0, Color.BLUE)  # 반지름 0은 건너뜀
	assert_int(b.points.size()).is_equal(InkBatch.SEGMENTS + 1)


## 효과 층의 겹: 모양끼리는 만든 차례 그대로 (한 겹), 고리는 그 위 따로 한 겹 (2026-12-03: 획·고리가 번갈면 그림이 바뀔 때마다
## 그리기 호출 — 성좌진 +6), 튐은 그 위, 숫자는 맨 위.
func test_fx_layer_keeps_shapes_in_one_layer_under_sparks_and_numbers() -> void:
	for kind in ["slash", "ribbon", "bolt"]:
		assert_int(FxLayer.layer_of(kind)).is_equal(0)
	assert_int(FxLayer.layer_of("fall")).is_equal(1)  # 별비: 떨어지는 그림끼리 묶임 (2026-12-03)
	assert_int(FxLayer.layer_of("ring")).is_equal(2)
	assert_int(FxLayer.layer_of("spark")).is_equal(3)
	assert_int(FxLayer.layer_of("number")).is_equal(4)


## stamp = draw_set_transform + draw_texture_rect: 돌린 자리의 네 점, 음수 높이는 자리 그대로 그림만 위아래 뒤집음.
func test_stamp_matches_transformed_texture_rect() -> void:
	var b := InkBatch.new()
	b.stamp(Transform2D(PI * 0.5, Vector2(10, 0)), Rect2(0, -2, 6, 4), Color.RED)
	var want := [Vector2(12, 0), Vector2(12, 6), Vector2(8, 6), Vector2(8, 0)]
	for k in 4:
		assert_vector(b.points[k]).is_equal_approx(want[k], Vector2.ONE * 0.001)
	assert_array(Array(b.uvs)).is_equal([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	b.clear()
	b.stamp(Transform2D.IDENTITY, Rect2(0, 2, 6, -4), Color.RED)
	assert_array(Array(b.points)).is_equal([Vector2(0, 2), Vector2(6, 2), Vector2(6, 6), Vector2(0, 6)])
	assert_array(Array(b.uvs)).is_equal([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])


func test_splash_is_blob_plus_six_drops_and_tex_quad_keeps_uvs() -> void:
	var b := InkBatch.new()
	b.splash(Vector2(10, 10), 20.0, Color.BLACK, 2.0)
	assert_int(b.points.size()).is_equal(19 + 6 * (InkBatch.SEGMENTS + 1))  # 덩어리 18점 + 가운데, 방울 여섯
	b.clear()
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	b.tex_quad(pts, cols, uv)
	assert_array(Array(b.uvs)).is_equal(Array(uv))
	assert_int(b.indices.size()).is_equal(6)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	b.flush(host, PlaceholderTexture2D.new())
	assert_int(b.uvs.size()).is_equal(0)


## 미리 계산해 둔 단위 덩어리(2026-12-03): 점은 Ink.blob 식 그대로, 같은 (seed, rough, squash)는 다시 계산하지 않는다.
func test_cached_blob_points_match_the_ink_blob_formula() -> void:
	var b := InkBatch.new()
	var center := Vector2(40, -12)
	for pass_i in 2:  # 두 번째는 저장해 둔 모양
		b.clear()
		b.blob(center, 33.0, Color.GREEN, 7.0, 0.3, 0.55)
		assert_vector(b.points[0]).is_equal(center)
		for i in 18:
			var a := TAU * i / 18
			var wobble := 1.0 + 0.3 * (sin(a * 3.0 + 7.0) * 0.6 + sin(a * 7.0 + 7.0 * 2.3) * 0.4)
			var want := center + Vector2(cos(a), sin(a) * 0.55) * 33.0 * wobble
			assert_vector(b.points[1 + i]).is_equal_approx(want, Vector2.ONE * 0.001)
		assert_int(b.colors.size()).is_equal(19)
		assert_int(b.indices[3 * 17 + 2]).is_equal(1)  # 마지막 삼각형이 첫 점으로 닫힌다


func test_shapes_after_others_keep_their_own_index_offsets() -> void:
	var b := InkBatch.new()
	b.stroke(Vector2.ZERO, Vector2(0, 9), 2.0, Color.RED)
	b.circle(Vector2(3, 3), 2.0, Color.RED, 6)
	assert_array(Array(b.indices.slice(0, 6))).is_equal([0, 1, 2, 0, 2, 3])
	assert_array(Array(b.indices.slice(6, 9))).is_equal([4, 5, 6])
	assert_int(b.indices[6 + 5 * 3 + 2]).is_equal(5)  # 원 마지막 삼각형은 둘레 첫 점(5)으로
	assert_int(b.colors.size()).is_equal(4 + 7)


## 한 번 만들어 둔 세모 차례 (12-23)도 하나씩 적던 것과 같다: 네모·부채꼴이 섞여도, 두 번째부터도.
func test_cached_indices_match_counting() -> void:
	for round in 2:
		var b := InkBatch.new()
		b.stamp(Transform2D.IDENTITY, Rect2(0, 0, 2, 2), Color.RED)
		b.blob(Vector2.ZERO, 5.0, Color.BLUE)
		b.stamp(Transform2D.IDENTITY, Rect2(0, 0, -2, 2), Color.GREEN)
		var want := [0, 1, 2, 0, 2, 3]
		for i in InkBatch.BLOB_N:
			want.append_array([4, 5 + i, 5 + (i + 1) % InkBatch.BLOB_N])
		var k := 4 + InkBatch.BLOB_N + 1
		want.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		assert_array(Array(b.indices)).is_equal(want)
		assert_int(b.colors.size()).is_equal(b.points.size())
		assert_object(b.colors[4]).is_equal(Color.BLUE)
		assert_object(b.colors[k]).is_equal(Color.GREEN)
	assert_array(Array(InkBatch.quad_run(3))).is_equal([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7, 8, 9, 10, 8, 10, 11])
	assert_array(Array(InkBatch.quad_run(1))).is_equal([0, 1, 2, 0, 2, 3])


## 성좌진 별빛살: 자리를 한 번만 셈해도 (12-23) 먹 그림자·빛 두 벌이 예전 셈과 같은 점이다.
func test_star_ray_points_match_two_pass_math() -> void:
	var fx: StarRayFx = auto_free(StarRayFx.new())
	var d := fx.data
	for t: float in [d.grow * 0.4, d.grow + d.break_time * 0.5]:
		for wide: float in [1.0, 2.0]:
			fx._ink_p.clear()
			fx._ray_p.clear()
			fx._ink_c.clear()
			fx._ray_c.clear()
			var r := PackedFloat32Array([30.0, -10.0, 0.8, 120.0, wide, t])
			fx._ray(r)
			for ink in [true, false]:
				var g := clampf(t / d.grow, 0.0, 1.0)
				var b := clampf((t - d.grow) / d.break_time, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - b, 2.0)
				var inner := 120.0 * (0.12 + 0.95 * e)
				var outer := maxf(120.0 * (1.0 - pow(1.0 - g, 3.0) + 0.08 * sin(PI * g) + d.drift_k * e), inner + 1.0)
				var w := d.width_px * wide * (1.0 - 0.6 * e) * (d.ink_width_k if ink else 1.0) * 0.5
				var dir := Vector2.from_angle(r[2])
				var side := dir.orthogonal()
				var o := Vector2(30, -10)
				var p0 := o + dir * inner
				var pm := o + dir * lerpf(inner, outer, 0.35)
				var p1 := o + dir * outer
				var want := [p0 - side * w * 0.3, pm - side * w, pm + side * w, p0 + side * w * 0.3,
					pm - side * w, p1 - side * w * 0.08, p1 + side * w * 0.08, pm + side * w]
				var got := fx._ink_p if ink else fx._ray_p
				for i in 8:
					assert_vector(got[i]).is_equal_approx(want[i], Vector2.ONE * 0.01)
				var col: Color = d.ink_color if ink else (d.ray_color.lightened(d.primary_light) if wide > 1.5 else d.ray_color)
				assert_float((fx._ink_c if ink else fx._ray_c)[7].a).is_equal_approx(col.a * (1.0 - b * b), 0.001)
