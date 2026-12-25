extends GdUnitTestSuite
## 대장 둘일 때 고르기 (BotTwoBoss): 기본은 꺼짐, 가까운 쪽, 조금 나은 것으로는 안 바꿈, 잘하는 사람은 약한 쪽.


func test_off_by_default() -> void:
	assert_bool(BotTwoBoss.ON).is_equal(OS.get_environment("HH_BOT_TWO") == "1")


func test_near_first() -> void:
	assert_int(BotTwoBoss.pick(PackedFloat32Array([400.0, 120.0]), PackedFloat32Array([1.0, 1.0]), -1, 0.0)).is_equal(1)


func test_sticks_to_the_current_one() -> void:
	var ds := PackedFloat32Array([200.0, 150.0])
	var hs := PackedFloat32Array([1.0, 1.0])
	assert_int(BotTwoBoss.pick(ds, hs, 0, 0.0)).is_equal(0)
	assert_int(BotTwoBoss.pick(PackedFloat32Array([300.0, 150.0]), hs, 0, 0.0)).is_equal(1)


func test_skilled_focuses_the_weak_one() -> void:
	var ds := PackedFloat32Array([200.0, 300.0])
	var hs := PackedFloat32Array([1.0, 0.3])
	assert_int(BotTwoBoss.pick(ds, hs, -1, 0.0)).is_equal(0)
	assert_int(BotTwoBoss.pick(ds, hs, -1, 300.0)).is_equal(1)
