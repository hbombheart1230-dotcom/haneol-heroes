extends GdUnitTestSuite
## 광개토 1번 가운데 푸른 덧색 금은 언제나 실제 갈래 위에 (갈래 수가 짝수여도).


func test_accent_sits_on_a_real_crack() -> void:
	for n in [1, 3, 4, 5, 6]:
		var f := FanWaveFx.accent_frac(n)
		var on_crack := false
		for i in n:
			if is_equal_approx((i + 0.5) / float(n), f):
				on_crack = true
		assert_bool(on_crack).override_failure_message("갈래 %d" % n).is_true()
	assert_float(FanWaveFx.accent_frac(3)).is_equal_approx(0.5, 0.0001)
