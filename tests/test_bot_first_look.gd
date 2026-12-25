extends GdUnitTestSuite
## 첫눈에 놓침 (BotFirstLook): 방금 뜬 다른 예고만 센다.


func after_test() -> void:
	BotFirstLook.WIN = 0.0
	BotFirstLook.GAIN = 1.0
	BotFirstLook.X = 1.0
	BotFirstLook.reset()


func test_only_fresh_tells_count() -> void:
	assert_int(BotFirstLook.fresh([0.0, 0.4, 0.9, 1.6], 0.5)).is_equal(2)
	assert_int(BotFirstLook.fresh([0.0, 0.4, 0.9, 1.6], 1.0)).is_equal(3)


func test_off_is_the_old_chance() -> void:
	BotFirstLook.WIN = 0.0
	BotFirstLook.reset()
	assert_float(BotFirstLook.roll([0.0, 5.0], 0.05, 0.08)).is_equal_approx(BotEyes.miss_chance(0.05, 0.08, 3), 0.0001)
	assert_float(BotFirstLook.roll([], 1.0, 0.0)).is_equal(1.0)  # 마구 치는 손: 늘 놓침


func test_window_and_gain() -> void:
	BotFirstLook.WIN = 0.5
	BotFirstLook.GAIN = 2.0
	BotFirstLook.reset()
	assert_float(BotFirstLook.roll([0.1, 5.0], 0.05, 0.08)).is_equal_approx(0.21, 0.0001)
	assert_float(float(BotFirstLook.c["was"])).is_equal_approx(0.21, 0.0001)
	assert_float(float(BotFirstLook.c["win05"])).is_equal_approx(0.13, 0.0001)
	assert_int(int(BotFirstLook.c["new05"])).is_equal(1)


func test_multiplier_stops_at_the_cap() -> void:
	assert_float(BotFirstLook.chance(0.1, 0.1, 1, 1.0, 0.5)).is_equal_approx(0.1, 0.0001)
	assert_float(BotFirstLook.chance(0.2, 0.2, 3, 1.0, 2.0)).is_equal_approx(BotProfile.MISS_CAP, 0.0001)
