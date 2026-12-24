extends GdUnitTestSuite
## 손 봇 9판 (BotPilsalOut, 12-23): 필살의 그려진 범위를 읽고 살 곳으로 나가는 규칙의 순수 시험.
## 새 모양(PilsalShape)이 없는 빌드(24 이하)에서는 모양 시험을 건너뛴다 — 그 빌드에서 봇은 8판까지와 같게 움직인다.


func test_spot_is_the_nearest_way_out() -> void:
	var outs := PackedVector2Array([Vector2(0, 180), Vector2(0, -180)])
	assert_vector(BotPilsalOut.spot(Vector2(0, 30), Vector2.ZERO, outs, 40.0)).is_equal(Vector2(0, 220))
	assert_vector(BotPilsalOut.spot(Vector2(0, -30), Vector2.ZERO, outs, 40.0)).is_equal(Vector2(0, -220))
	assert_vector(BotPilsalOut.spot(Vector2.ZERO, Vector2.ZERO, PackedVector2Array(), 40.0)).is_equal(Vector2.INF)


func test_nothing_to_read_without_a_range() -> void:
	BotPilsalOut.reset()
	assert_bool(BotPilsalOut.reading(null)).is_false()
	assert_array(BotPilsalOut.keep([1, 2], null)).is_equal([1, 2])
	assert_bool(BotPilsalOut.has()).is_equal(ResourceLoader.exists(BotPilsalOut.SHAPE_PATH))


## 새 모양마다: 굳은 자리(가운데)에서 고른 살 자리는 정말 범위 밖이고, 방향이 그 손의 오차만큼 빗나간 내닫기(가장 짧은 233px)도 밖에 닿는다 — 좁은 모양은 사람도 못 맞추는 만큼만.
func test_spot_is_outside_for_every_new_shape() -> void:
	if not BotPilsalOut.has():
		return
	var shape: Variant = load(BotPilsalOut.SHAPE_PATH)
	var dir := Vector2(0.6, 0.8)
	for row: Array in [[4, 190.0, 0.0], [5, 128.0, 0.0], [6, 190.0, 0.0], [7, 185.0, 140.0], [8, 182.0, 78.0], [9, 185.0, 130.0], [10, 160.0, 0.0], [11, 190.0, 0.0], [12, 185.0, 110.0]]:
		var kind: int = row[0]
		if not bool(shape.made(kind)):
			continue
		var outs: PackedVector2Array = shape.outs(kind, dir, row[1])
		assert_int(outs.size()).override_failure_message("모양 %d: 살 곳 없음" % kind).is_greater(0)
		var to := BotPilsalOut.spot(Vector2.ZERO, Vector2.ZERO, outs, BotPilsalOut.PAST)
		assert_bool(bool(shape.inside(kind, Vector2.ZERO, dir, row[1], Vector2.ZERO, row[2]))).override_failure_message("모양 %d: 가운데가 안이 아님" % kind).is_true()
		assert_bool(bool(shape.inside(kind, Vector2.ZERO, dir, row[1], to, row[2]))).override_failure_message("모양 %d: 고른 살 자리가 안" % kind).is_false()


func test_version_counts_the_range_reading() -> void:
	assert_int(BotFloorSee.VER).is_equal(111 if BotFloorSee.ON else 11)
