extends GdUnitTestSuite
## 빗나간 쇠사슬은 예고 띠 안에만 놓인다 (37): 맞지 않은 영웅 위를 지나가 맞은 것처럼 보이던 것.

const HALF := 45.0


func _off(at: Vector2, from: Vector2, dir: Vector2) -> float:
	return absf((at - from).dot(dir.orthogonal()))


## 순수: 옆으로 벗어난 점만 가장자리로, 띠 안의 점과 길이 방향은 그대로.
func test_only_the_stray_points_move() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(50, 10), Vector2(100, 90), Vector2(150, -80), Vector2(200, 0)])
	var out := ChainLinks.kept(pts, Vector2.ZERO, Vector2.RIGHT, 30.0)
	assert_vector(out[1]).is_equal(pts[1])
	assert_vector(out[2]).is_equal(Vector2(100, 30))
	assert_vector(out[3]).is_equal(Vector2(150, -30))
	assert_vector(out[4]).is_equal(pts[4])


## 손 높이에서 나온 사슬이 처지고 떨어지는 동안에도 손 앞 4분의 1을 지나면 늘 띠 안. 어느 쪽으로 던져도.
func test_a_missed_chain_stays_inside_the_band() -> void:
	for deg in [0.0, 60.0, 90.0, 180.0, 240.0]:
		var dir := Vector2.from_angle(deg_to_rad(deg))
		var host := auto_free(Node2D.new()) as Node2D
		add_child(host)
		var links := ChainLinks.make(host, BossChainView.LINKS, Color.BLACK, Vector2(0, 77), true)
		var hand := Vector2(0, -60)
		links.begin_fly(hand + Vector2(90, 0), hand)
		links.keep_in(Vector2.ZERO, dir, HALF)
		for i in 40:
			if i == 6:
				links.begin_left()
			links.tick(1.0 / 60.0, hand, dir * 480.0 * minf(i / 5.0, 1.0), 1.0)
			var pts := links.a.points
			for k in range(ceili(pts.size() * 0.25), pts.size()):
				assert_float(_off(pts[k], Vector2.ZERO, dir)).override_failure_message("%s° %d틀 %d점" % [deg, i, k]).is_less_equal(HALF)


## 맞은 사슬과 다른 사슬은 예전 그대로 (막는 띠 없음).
func test_other_chains_are_free() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	assert_float(ChainLinks.make(host, BossChainView.LINKS, Color.BLACK, Vector2.ZERO).band_half).is_equal(0.0)
