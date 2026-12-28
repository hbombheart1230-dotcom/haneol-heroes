extends GdUnitTestSuite
## 공용 스위트 시작 훅 (GameTimeResetHook, 19.2.1): 앞 스위트가 남긴 멈춤·시각 공급자가 다음 스위트로 새지 않는다.


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	GameTimeResetHook.reset()


## 멈춘 시각 공급자 + 와키 A 맞힘 멈춤(0.05)이 남은 상태 → 초기화하면 실제 시각, 멈춤 없음, 엔진 배율 1.
func test_reset_clears_a_stuck_stop() -> void:
	GameTime.clock = func() -> int: return 0  # 시각이 안 가는 공급자 (시험·시뮬이 남긴 것)
	GameTime.merge_gap_ms = 120
	GameTime.stop(get_tree(), 0.08, 0.05)
	assert_bool(GameTime.is_stopped()).is_true()
	assert_float(Engine.time_scale).is_equal_approx(0.05, 0.001)
	GameTimeResetHook.reset()
	assert_bool(GameTime.clock.is_valid()).is_false()
	assert_bool(GameTime.is_stopped()).is_false()
	assert_int(GameTime.merge_gap_ms).is_equal(0)
	assert_float(Engine.time_scale).is_equal(1.0)


## 훅은 스위트 시작 사건에서만 초기화한다 (시험 하나하나 사이엔 스위트가 넣은 설정을 지우지 않게).
func test_resets_only_on_suite_start() -> void:
	var hook := GameTimeResetHook.new()
	GameTime.merge_gap_ms = 120
	hook._on_event(GdUnitEvent.new().test_before(GdUnitGUID.new()))
	assert_int(GameTime.merge_gap_ms).is_equal(120)
	hook._on_event(GdUnitEvent.new().suite_before("res://tests/x.gd", "x", 1))
	assert_int(GameTime.merge_gap_ms).is_equal(0)


## 앞 스위트가 남긴 난이도(보통 = 한 줄 셋)도 되돌린다: 넓게 4장이 4장으로 셈해지게 (34).
func test_reset_clears_a_left_over_difficulty() -> void:
	SkillGrowthData.mode = 0
	assert_int(SkillRows.wide_of(SkillRows.level_for(4, 0))).is_equal(3)
	assert_str(GameTimeResetHook.leftover()).contains("mode 0")
	GameTimeResetHook.reset()
	assert_int(SkillRows.wide_of(SkillRows.level_for(4, 0))).is_equal(4)


## project.godot에 켜져 있다 (빠지면 순서 누수가 다시 난다).
func test_registered_in_project_settings() -> void:
	var hooks: Dictionary = ProjectSettings.get_setting("gdunit4/hooks/session_hooks", {})
	assert_bool(hooks.get("res://tests/game_time_reset_hook.gd", false)).is_true()


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
