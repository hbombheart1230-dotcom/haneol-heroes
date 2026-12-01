extends GdUnitTestSuite
## MissSweep.threshold (순수): 이김률 곡선에서 50% 문턱 보간.

const P: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]


func test_interpolates_crossing() -> void:
	var th := MissSweep.threshold(P, [1.0, 1.0, 0.75, 0.25, 0.0])
	assert_float(th["miss50"]).is_equal_approx(0.375, 0.0001)  # 0.75 → 0.25 사이 가운데


func test_wall_and_easy() -> void:
	assert_float(MissSweep.threshold(P, [0.25, 0.0, 0.0, 0.0, 0.0])["miss50"]).is_equal(-1.0)
	assert_float(MissSweep.threshold(P, [1.0, 1.0, 1.0, 0.875, 0.5])["miss50"]).is_equal(2.0)


func test_exact_half_counts_as_pass() -> void:
	assert_float(MissSweep.threshold(P, [1.0, 0.5, 0.0, 0.0, 0.0])["miss50"]).is_equal_approx(0.15, 0.0001)
