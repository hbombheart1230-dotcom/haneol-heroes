extends GdUnitTestSuite
## 아군 달리기 (35 사용자 "이동할때 떠보이는거 다 바꿔"): 칸은 나간 거리로 넘어가고, 디딘 발은 땅 한 자리에 박혀 있고, 그림자는 그 발 밑에 있다.

const FOOT := preload("res://data/vfx/ally/setpiece/silla_wall.tres")
const CAV := preload("res://data/vfx/ally/setpiece/cavalry_manchuria.tres")


func _runs() -> Array:
	return [[FOOT.crowd, Vector2.UP], [CAV.crowd, Vector2.RIGHT]]


## 시트에서 달리는 줄 수.
func _rows(c: SetPieceCrowdData) -> int:
	return c.gait.feet.size() / c.cells.x


func test_tables_fit_the_sheet() -> void:
	for run: Array in _runs():
		var c: SetPieceCrowdData = run[0]
		var g := c.gait
		assert_int(g.cells.size()).is_equal(c.cells.x)
		assert_int(g.shares.size()).is_equal(c.cells.x)
		assert_int(g.planted.size()).is_equal(c.cells.x)
		assert_int(g.feet.size() % c.cells.x).is_equal(0)
		assert_int(_rows(c)).is_between(2, c.cells.y)  # 시트의 나머지 줄은 달리기가 아니다 (신라: 싸우는 자세)
		var seen := {}
		for n in g.cells:
			seen[n] = true
		assert_int(seen.size()).override_failure_message("한 바퀴에 모든 칸을 쓴다").is_equal(c.cells.x)
	assert_int(FOOT.crowd.gait.cells.size()).is_equal(8)
	assert_int(_rows(FOOT.crowd)).is_equal(3)  # 방패·긴 창·깃발


## 그려진 발끝 = 몸 + 칸 안 발 자리 + 아랫변을 옮긴 몫. 한 번 디딘 동안 이 자리가 움직이지 않는다 (기준 6px 이하).
func test_a_planted_foot_does_not_slide() -> void:
	for run: Array in _runs():
		var c: SetPieceCrowdData = run[0]
		var g := SetPieceGait.new(c.gait, c.size, c.foot)
		for row in _rows(c):
			var at_step := {}
			var most := 0.0
			var last := Vector2.ZERO
			for px in range(0, int(c.gait.stride * 2.0), 3):
				g.at(px / c.gait.stride, row, run[1])
				if px > 0:
					assert_float((run[1] * px + g.under).distance_to(last)).override_failure_message("그림자가 튀면 떨려 보인다 (칸 %d)" % g.cell).is_less(52.0)  # 발을 바꿔 딛는 한 칸에서 그림 속 발끝이 옮겨 가는 만큼 (보병 44, 말 35)
				last = run[1] * px + g.under
				if not g.grounded:
					assert_float(g.lift).is_between(0.0, 1.0)
					most = maxf(most, g.slip.length())
					continue
				var k: int = c.gait.cells.find(g.cell)
				var deep := c.gait.feet[row * c.cells.x + k].y
				var drawn: Vector2 = run[1] * px + g.bob + g.foot_at(row, k) + g.low(g.slip) * deep  # 윗변은 그대로, 아랫변만 옮긴 그림에서 발끝이 있는 자리
				assert_vector(drawn).is_equal_approx(run[1] * px + g.under, Vector2(0.1, 0.1))  # 그림자가 발 바로 밑
				var first: Vector2 = at_step.get_or_add(g.steps, drawn)
				assert_float(drawn.distance_to(first)).is_less(1.0)
				most = maxf(most, g.slip.length())
			assert_int(at_step.size()).is_greater_equal(4)
			assert_float(most).override_failure_message("그림을 너무 늘이면 다리가 고무 같다: %.1f" % most).is_less(56.0)


## 가는 거리가 같으면 시간과 상관없이 같은 칸: 서 있으면 발도 선다.
func test_cells_follow_the_way_gone() -> void:
	var c: SetPieceCrowdData = FOOT.crowd
	var g := SetPieceGait.new(c.gait, c.size, c.foot)
	var cells := {}
	for px in int(c.gait.stride):
		g.at(px / c.gait.stride, 0, Vector2.UP)
		cells[g.cell] = true
	assert_int(cells.size()).is_equal(8)


## 화면이 움직이거나 옆으로 비켜도 디딘 발은 닿은 자리에 남고, 다음 디딤에서 새로 잡는다. 비킴은 멀리서부터 조금씩.
func test_a_planted_foot_stays_when_the_screen_moves() -> void:
	var p := SetPiecePainter.new(auto_free(Node2D.new()))
	assert_vector(p.hold_foot(0, 5, Vector2(100, 50))).is_equal(Vector2.ZERO)
	assert_vector(p.hold_foot(0, 5, Vector2(112, 44))).is_equal(Vector2(-12, 6))
	assert_vector(p.hold_foot(0, 5, Vector2(200, 50))).is_equal(Vector2(-40, 0))
	assert_vector(p.loosen_foot(0, 0.5)).is_equal(Vector2(-20, 0))
	assert_vector(p.hold_foot(0, 6, Vector2(130, 40))).is_equal(Vector2.ZERO)
	assert_float(p.turns_of(0, Vector2(0, 500), Vector2.UP, 100.0, 2.0)).is_equal(2.0)
	assert_float(p.turns_of(0, Vector2(30, 450), Vector2.UP, 100.0, 9.0)).is_equal_approx(2.5, 0.001)
	assert_float(SetPiecePainter.dodge_share(600.0, 110.0, 520.0)).is_equal(0.0)
	assert_float(SetPiecePainter.dodge_share(-60.0, 110.0, 520.0)).is_equal(1.0)
	for i in 30:
		var was: Vector2 = p._eases.get(3, Vector2.ZERO)
		assert_float(p.dodge_ease(3, Vector2(150, 0), 12.0).distance_to(was)).is_less_equal(12.01)


## 걸음 자료가 비어도 장면이 열린다.
func test_no_table_is_safe() -> void:
	var g := SetPieceGait.new(null, Vector2(240, 320), Vector2(0.5, 0.9))
	g.at(0.1, 0, Vector2.UP)
	assert_bool(is_finite(g.low(g.slip).y)).is_true()


## 떠 보이지 않게: 한 바퀴에서 두 발(네 발)이 다 뜬 몫은 2할 아래.
func test_little_of_the_run_is_in_the_air() -> void:
	for run: Array in _runs():
		var c: SetPieceCrowdData = run[0]
		var air := 0.0
		var all := 0.0
		for k in c.gait.shares.size():
			all += c.gait.shares[k]
			air += c.gait.shares[k] if c.gait.planted[k] < 0 else 0.0
		assert_float(air / all).is_less(0.2)
