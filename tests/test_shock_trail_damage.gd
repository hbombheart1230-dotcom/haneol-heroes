extends TrailMovingRig
## 남은 벼락이 움직이는 졸병 열에게: 완성의 1.2~1.3배 (메인 12-26). 판마다 파일 하나: 나란히 돌아 오래 걸리지 않게.


@warning_ignore("unused_parameter")
func test_sweeps_a_moving_crowd(timeout := 900000) -> void:
	assert_float(await _pair("떼 열", [])).is_between(1.1, 1.35)
