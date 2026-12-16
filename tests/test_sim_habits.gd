extends GdUnitTestSuite
## 사람 봇 버릇 (SimHabits, 12-17): 기본 끔이면 예전 봇 그대로.


func after_test() -> void:
	SimHabits.BACKOFF = OS.get_environment("HH_HUMAN_BACKOFF") == "1"
	SimHabits.DASH_NEED = OS.get_environment("HH_HUMAN_DASH_NEED") == "1"
	SimHabits.reset()


func test_off_by_default_changes_nothing() -> void:
	SimHabits.BACKOFF = false
	SimHabits.DASH_NEED = false
	assert_bool(SimHabits.backing(0.0)).is_false()
	assert_bool(SimHabits.back_off(null)).is_false()
	assert_bool(SimHabits.walking(null)).is_false()


func test_backing_window() -> void:
	SimHabits.BACKOFF = true
	SimHabits._back_until = 10.0
	assert_bool(SimHabits.backing(9.9)).is_true()
	assert_bool(SimHabits.backing(10.1)).is_false()
	assert_bool(SimHuman.may_hit(null, 9.9)).is_false()  # 물러서는 동안 안 침
