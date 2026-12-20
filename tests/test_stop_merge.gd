extends GdUnitTestSuite
## 멈춤 한 박자로 묶기 C (시험판 9 "와장창 끊김", 사용자 결정 2026-12-01): 앞 멈춤이 끝나고 0.25초 안에 오는 0.2초보다 짧은 멈춤은
## 건너뛰고, 이름 붙은 순간(important: 반격·넷째 탭 마무리·마무리 처치·컷인·보스 끝·착지)은 늘 건다. 시계는 손으로.

var _t := [0]


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
	GameTime.reset()
	GameTime.clock = func() -> int: return _t[0]
	GameTime.merge_gap_ms = 250
	GameTime.merge_keep_s = 0.2


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	GameTime.reset_all()
	GameTime.clock = Callable()


func test_data_turns_it_on() -> void:
	var f := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_float(f.stop_merge_gap).is_equal_approx(0.25, 0.001)
	assert_float(f.stop_merge_keep).is_equal_approx(0.2, 0.001)
	assert_float(CombatFeelData.new().stop_merge_gap).is_equal(0.0)  # 코드 기본값은 꺼짐


func test_short_stop_right_after_one_is_skipped() -> void:
	GameTime.stop(get_tree(), 0.07)
	assert_bool(GameTime.is_stopped()).is_true()
	_t[0] = 100  # 앞 멈춤(0.07)이 끝난 지 0.03초
	assert_bool(GameTime.is_stopped()).is_false()
	GameTime.stop(get_tree(), 0.06)
	assert_bool(GameTime.is_stopped()).is_false()  # 묶여 건너뜀


func test_important_and_long_stops_always_go_through() -> void:
	GameTime.stop(get_tree(), 0.07)
	_t[0] = 100
	GameTime.stop(get_tree(), 0.09, 0.08, 0.0, true)  # 반격 = 이름 붙은 순간
	assert_bool(GameTime.is_stopped()).is_true()
	_t[0] = 300
	GameTime.stop(get_tree(), 0.26, 0.25)  # 컷인처럼 긴 멈춤 (0.2초 넘음)
	assert_bool(GameTime.is_stopped()).is_true()


func test_after_the_gap_short_stops_work_again() -> void:
	GameTime.stop(get_tree(), 0.07)
	_t[0] = 70 + 260  # 끝나고 0.26초
	GameTime.stop(get_tree(), 0.06)
	assert_bool(GameTime.is_stopped()).is_true()


func test_off_means_old_behaviour() -> void:
	GameTime.merge_gap_ms = 0
	GameTime.stop(get_tree(), 0.07)
	_t[0] = 100
	GameTime.stop(get_tree(), 0.06)
	assert_bool(GameTime.is_stopped()).is_true()


func test_signature_calls_are_marked_important() -> void:
	for p in ["res://scripts/fx/parry_fx.gd", "res://scripts/skills/finisher_bite.gd", "res://scripts/fx/skill_cutin.gd",
			"res://scripts/fx/feedback_kill.gd", "res://scripts/combat/boss_staging.gd", "res://scripts/world/zone_hop_fx.gd"]:
		var re := RegEx.create_from_string(", true, [^,()]+, &\"[a-z_0-9]+\"\\)")  # important = true, 그다음 ease_in·출처 tag
		assert_object(re.search(FileAccess.get_file_as_string(p))).override_failure_message(p).is_not_null()


## reset은 묶기 설정을 남기고(판 시작이 Feedback 설정을 안 지우게), reset_all은 설정·기록까지 비운다. 기록은 최근 TRACE_MAX개만.
func test_reset_keeps_config_reset_all_clears_and_trace_is_capped() -> void:
	GameTime.reset()
	assert_int(GameTime.merge_gap_ms).is_equal(250)
	GameTime.tracing = true
	for i in GameTime.TRACE_MAX + 20:
		_t[0] = i * 1000
		GameTime.stop(get_tree(), 0.3)
	assert_int(GameTime.trace.size()).is_equal(GameTime.TRACE_MAX)
	GameTime.reset_all()
	assert_int(GameTime.merge_gap_ms).is_equal(0)
	assert_bool(GameTime.tracing).is_false()
	assert_int(GameTime.trace.size()).is_equal(0)
