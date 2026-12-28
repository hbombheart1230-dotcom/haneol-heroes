extends TrailMovingRig
## 남은 벼락이 쫓아오는 대장 하나에게: 완성의 0.7~0.85배 (메인 12-26).


@warning_ignore("unused_parameter")
func test_is_weaker_on_a_lone_boss(timeout := 900000) -> void:
	assert_float(await _pair("대장 하나", [BOSS])).is_between(0.65, 0.95)
