extends GdUnitTestSuite
## 처치 자국·먹방울은 붓 그림 한 장(네 점)씩 (2026-12-03: 몰릴 때 점 백여 개짜리 모양을 매 틀 만들던 몫을 줄임), 방울 상한.


func test_stamp_is_four_points_of_brush_art() -> void:
	var b := InkBatch.new()
	KillFx._stamp(b, Vector2(100, 50), 10.0, 0.0, Color.BLACK)
	assert_int(b.points.size()).is_equal(4)
	assert_int(b.uvs.size()).is_equal(4)
	assert_vector(b.points[0]).is_equal_approx(Vector2(90, 40), Vector2.ONE * 0.01)
	assert_vector(b.points[2]).is_equal_approx(Vector2(110, 60), Vector2.ONE * 0.01)
	KillFx._stamp(b, Vector2.ZERO, 0.0, 0.0, Color.BLACK)  # 다 사그라진 것은 안 그림
	assert_int(b.points.size()).is_equal(4)


func test_drop_cap() -> void:
	var feel := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_int(feel.max_drops).is_equal(72)
	var k: KillFx = auto_free(KillFx.new(feel))
	k.drops(Vector2.ZERO, Vector2.UP, 200)
	assert_int(k.drop_count()).is_equal(72)
