extends GdUnitTestSuite
## 굽기 발 맞춤 (BakeSnap, 12-28): 방향마다 가운데 값이 땅 줄에 오고, band가 있으면 칸마다 그 띠 안으로.


func _dot(y: int) -> Image:
	var img := Image.create_empty(8, 40, false, Image.FORMAT_RGBA8)
	for x in 3:
		img.set_pixel(x, y, Color.WHITE)
	return img


func test_low_ignores_one_pixel_dust() -> void:
	var img := _dot(24)
	img.set_pixel(5, 35, Color.WHITE)
	assert_int(BakeSnap.low(img)).is_equal(4)


func test_shift_per_direction_and_band() -> void:
	var lows := PackedInt32Array([10, 20, 30])
	assert_array(Array(BakeSnap.shifts(lows, {"row": 25}))).is_equal([5, 5, 5])
	assert_array(Array(BakeSnap.shifts(lows, {"row": 25.0, "band": 4.0}))).is_equal([11, 5, -1])  # 21·25·29 줄


func test_moved_keeps_pixels() -> void:
	assert_int(BakeSnap.low(BakeSnap.moved(_dot(24), 7))).is_equal(11)
