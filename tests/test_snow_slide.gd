extends GdUnitTestSuite
## 갈다합 필살의 눈 (30): 앞 끝 = 맞는 끝, 살 곳에는 눈이 안 떨어진다, 풀면 눈은 발 둘레에만.

const FRAME := "res://data/combat/frame_gyeongbok.tres"


func _d() -> SnowSlideData:
	return (load(FRAME) as BossFrameData).pilsal_slide


func _slide(dir: Vector2) -> SnowSlide:
	var s: SnowSlide = auto_free(SnowSlide.new())
	s.setup(_d(), Vector2(40, 10), dir, 280.0, 0.8)
	add_child(s)
	s.set_process(false)
	return s


func test_same_snow_hangs_and_slides() -> void:
	var f := load(FRAME) as BossFrameData
	assert_object(f.pilsal_slide).is_not_null()
	assert_object(f.pilsal_answer.still_snow).is_same(f.pilsal_slide)
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.HALF)


## 앞 끝은 뒤에서 와서, 칠 때 정확히 줄 앞까지. 되돌아가지 않고, 칠 무렵에야 영웅을 지난다.
func test_front_meets_the_line_at_the_blow() -> void:
	var d := _d()
	assert_float(SnowSlide.front_at(d, 280.0, 1.0)).is_equal_approx(280.0 - d.lip_px, 0.01)
	assert_float(SnowSlide.front_at(d, 280.0, 0.0)).is_equal_approx(-d.start_px, 0.01)
	var last := -INF
	for i in 21:
		var x := SnowSlide.front_at(d, 280.0, i / 20.0)
		assert_float(x).is_greater_equal(last)
		last = x
	assert_float(SnowSlide.front_at(d, 280.0, 0.8)).is_less(0.0)


## 친 뒤 꼬리가 앞 끝까지 쓸려 와 남지 않는다.
func test_tail_catches_up() -> void:
	var d := _d()
	assert_float(SnowSlide.depth_after(d, 0.0)).is_equal_approx(d.depth_px, 0.01)
	assert_float(SnowSlide.depth_after(d, 0.07 + d.tail_sec)).is_equal_approx(0.0, 0.01)


## 구르는 덩이도 튀는 조각도 살 곳 줄을 넘지 않는다 (줄이 어느 쪽이든).
func test_nothing_lands_in_the_safe_half() -> void:
	for dir: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		var s := _slide(dir)
		s._front = SnowSlide.front_at(s.d, 280.0, 1.0)
		for b: Vector4 in s._big + s._small:
			assert_float((s._spot(b, b.z) - s.center).dot(dir) + b.z).is_less_equal(280.0)
		s.strike()
		assert_int(s._balls.bits.size()).is_greater(20)
		for i in 60:
			s._balls.step(1.0 / 60.0)
			s._balls.fence(s.center, dir, 280.0 - s.d.lip_px)
			for b in s._balls.bits:
				assert_float((b.at - s.center).dot(dir) + b.r).is_less_equal(280.0)


## 풀면 눈은 발 둘레에: 몸통 자리(발 위 가운데)에는 쌓이지 않고 양옆과 앞에 고루.
func test_heap_leaves_the_body_clear() -> void:
	var sides := Vector2i.ZERO
	for i in 40:
		for far: float in [0.0, 1.0]:
			var at := PilsalSnowView.heap_spot(i / 39.0, 60.0, far)
			assert_bool(absf(at.x) < 40.0 and at.y < 15.0).is_false()
			sides += Vector2i(int(at.x < -30.0), int(at.x > 30.0))
	assert_int(sides.x).is_greater(15)
	assert_int(sides.y).is_greater(15)


## 처마는 쌓일수록 내려오되 대장 머리는 덮지 않는다.
func test_ledge_hangs_above_the_head() -> void:
	var view := Rect2(0, 0, 720, 1280)
	var d := _d()
	assert_float(PilsalSnowView.hang_y(view, 1.0, d.hang, 900.0)).is_greater(PilsalSnowView.hang_y(view, 0.0, d.hang, 900.0))
	assert_float(PilsalSnowView.hang_y(view, 1.0, d.hang, 260.0)).is_less(260.0)
	assert_float(PilsalSnowView.hang_y(view, 1.0, d.hang, -500.0)).is_greater(100.0)


func test_chunks_land_together() -> void:
	for late: float in [0.0, 0.15, 0.3]:
		assert_float(PilsalSnowView.chunk_k(1.0, late)).is_equal_approx(1.0, 0.001)
		assert_float(PilsalSnowView.chunk_k(late, late)).is_equal_approx(0.0, 0.001)


## 떨어지는 덩이는 몸 양옆을 지나 발치에서야 안으로 든다.
func test_chunks_pass_beside_the_body() -> void:
	var to := Vector2(0, 40)
	for i in 21:
		var at := PilsalSnowView.chunk_at(Vector2(100, -400), to, i / 20.0)
		if at.y < -90.0:
			assert_float(at.x).is_equal_approx(100.0, 0.01)
	assert_vector(PilsalSnowView.chunk_at(Vector2(100, -400), to, 1.0)).is_equal_approx(to, Vector2.ONE * 0.01)


func test_snow_shaders_are_warmed() -> void:
	assert_array(FxWarmup.collect([load(FRAME)])["flow"]).contains([SnowBalls.SHADER, SnowBalls.MASS])
