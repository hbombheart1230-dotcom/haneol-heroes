extends GdUnitTestSuite
## 120Hz 화면 그리기 60 묶음 (FrameCap): 120 언저리에서만, headless·빠른 봇·60/90Hz는 그대로.


func test_wants_only_around_120hz() -> void:
	assert_bool(FrameCap.wants(false, 60, 120.0)).is_true()
	assert_bool(FrameCap.wants(false, 60, 119.9)).is_true()
	assert_bool(FrameCap.wants(false, 60, 60.0)).is_false()
	assert_bool(FrameCap.wants(false, 60, 90.0)).is_false()
	assert_bool(FrameCap.wants(false, 60, 144.0)).is_false()


func test_headless_and_fast_bots_untouched() -> void:
	assert_bool(FrameCap.wants(true, 60, 120.0)).is_false()
	assert_bool(FrameCap.wants(false, 240, 120.0)).is_false()


func test_apply_does_nothing_headless() -> void:
	var before := Engine.max_fps
	assert_bool(FrameCap.apply()).is_false()
	assert_int(Engine.max_fps).is_equal(before)
