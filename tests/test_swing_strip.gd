extends GdUnitTestSuite
## 칼질 띠 사임당 방식 (12-18 시제품): 그어지는 동안 자라고, 판정 순간 가장 굵고 진하며, 끝이 가늘고, 꼬리부터 마른다.


func test_volume_peaks_at_judgment() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	var pk := sw.peak_t()
	assert_float(sw.volume(pk)).is_equal_approx(1.0, 0.001)
	assert_float(sw.volume(0.0)).is_less(sw.volume(pk))
	assert_float(sw.volume(sw.life())).is_less(sw.volume(pk))
	assert_float(sw.ink(pk)).is_greater(sw.ink(sw.draw + sw.hold))


func test_drawn_over_swing_time() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	assert_float(sw.shown(0.0)).is_equal(0.0)
	assert_float(sw.shown(sw.draw * 0.5)).is_between(0.3, 0.95)
	assert_float(sw.shown(sw.draw)).is_equal_approx(1.0, 0.001)
	assert_float(sw.draw).is_greater_equal(0.1)  # 0.05초에 번쩍 나타나지 않게 (사용자 12-18)


func test_tail_thins_and_dries_late() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	assert_float(sw.profile(1.0)).is_less(sw.profile(0.5))
	assert_float(sw.alive(sw.draw + sw.hold)).is_equal_approx(1.0, 0.001)
	assert_float(sw.alive(sw.life())).is_equal_approx(0.0, 0.001)


func test_final_peaks_on_final_hit() -> void:
	var f := YiFinisherFrame.get_default()
	assert_object(f.swing_final).is_not_null()
	assert_float(f.swing_final.draw).is_greater_equal(0.2)
