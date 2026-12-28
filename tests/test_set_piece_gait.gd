extends GdUnitTestSuite
## 아군 달리기 (35 사용자 "이동할때 떠보이는거 다 바꿔"): 칸은 나간 거리로 넘어가고, 디딘 발은 땅 한 자리에 박혀 있고, 그림자는 그 발 밑에 있다.

const FOOT := preload("res://data/vfx/ally/setpiece/silla_wall.tres")
const CAV := preload("res://data/vfx/ally/setpiece/cavalry_manchuria.tres")


func _runs() -> Array:
	return [[FOOT.crowd, Vector2.UP], [CAV.crowd, Vector2.RIGHT]]


func test_tables_fit_the_sheet() -> void:
	for run: Array in _runs():
		var c: SetPieceCrowdData = run[0]
		var g := c.gait
		assert_int(g.cells.size()).is_equal(c.cells.x)
		assert_int(g.shares.size()).is_equal(c.cells.x)
		assert_int(g.planted.size()).is_equal(c.cells.x)
		assert_int(g.feet.size()).is_equal(c.cells.x * c.cells.y)
		var seen := {}
		for n in g.cells:
			seen[n] = true
		assert_int(seen.size()).override_failure_message("한 바퀴에 모든 칸을 쓴다").is_equal(c.cells.x)
	assert_int(FOOT.crowd.gait.cells.size()).is_equal(8)


## 그려진 발끝 = 몸 + 칸 안 발 자리 + slip. 한 번 디딘 동안 이 자리가 움직이지 않는다 (기준 6px 이하).
func test_a_planted_foot_does_not_slide() -> void:
	for run: Array in _runs():
		var c: SetPieceCrowdData = run[0]
		var g := SetPieceGait.new(c.gait, c.size, c.foot)
		for row in c.cells.y:
			var at_step := {}
			var most := 0.0
			for px in range(0, int(c.gait.stride * 2.0), 3):
				g.at(px / c.gait.stride, row, run[1])
				if not g.grounded:
					assert_float(g.lift).is_between(0.0, 1.0)
					continue
				var k: int = c.gait.cells.find(g.cell)
				var drawn: Vector2 = run[1] * px + g.foot_at(row, k) + g.slip
				assert_vector(drawn).is_equal_approx(run[1] * px + g.under, Vector2(0.1, 0.1))  # 그림자가 발 바로 밑
				var first: Vector2 = at_step.get_or_add(g.steps, drawn)
				assert_float(drawn.distance_to(first)).is_less(1.0)
				most = maxf(most, g.slip.length())
			assert_int(at_step.size()).is_greater_equal(4)
			assert_float(most).override_failure_message("그림을 너무 늘이면 다리가 고무 같다: %.1f" % most).is_less(48.0)


## 가는 거리가 같으면 시간과 상관없이 같은 칸: 서 있으면 발도 선다.
func test_cells_follow_the_way_gone() -> void:
	var c: SetPieceCrowdData = FOOT.crowd
	var g := SetPieceGait.new(c.gait, c.size, c.foot)
	var cells := {}
	for px in int(c.gait.stride):
		g.at(px / c.gait.stride, 0, Vector2.UP)
		cells[g.cell] = true
	assert_int(cells.size()).is_equal(8)
