extends GdUnitTestSuite
## 전장 물건 세기 (12-26, BotWorldLog): 기본은 꺼짐, 순수 셈 둘.


func test_off_by_default() -> void:
	assert_bool(BotWorldLog.ON).is_equal(OS.get_environment("HH_BOT_WORLD") == "1")


func test_around_counts_only_inside() -> void:
	var foes := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(300, 0)])
	assert_int(BotWorldLog.around(Vector2.ZERO, foes, 170.0)).is_equal(2)


func test_behind_is_on_the_far_side_of_the_stone() -> void:
	assert_vector(BotWorldLog.behind(Vector2(-200, 0), Vector2.ZERO, 40.0, 20.0)).is_equal_approx(Vector2(60, 0), Vector2.ONE * 0.01)


func test_report_sums_devices_over_zones() -> void:
	BotWorldLog.reset(null)
	BotWorldLog._rep = {1: {"keg_blasts": 2}, 2: {"keg_blasts": 3}}
	assert_int(BotWorldLog.report()["rep"]["keg_blasts"]).is_equal(5)
	BotWorldLog.reset(null)
