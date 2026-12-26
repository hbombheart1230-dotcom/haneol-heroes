extends TrailMovingRig
## 남은 벼락이 대장과 떼가 섞인 판, 정예 하나, 중장 하나에게.


@warning_ignore("unused_parameter")
func test_a_boss_in_a_crowd(timeout := 900000) -> void:
	assert_float(await _pair("대장과 떼", [BOSS, null])).is_greater(1.0)


@warning_ignore("unused_parameter")
func test_lone_officers(timeout := 900000) -> void:
	for row: Array in [["정예 하나", ELITE], ["중장 하나", CHIEF]]:
		assert_float(await _pair(row[0], [row[1]])).is_between(0.5, 1.3)
