extends GdUnitTestSuite
## 우두머리 원거리 견제 (build/plan/boss_ranged_12-03.md, 메인 결정 2026-12-03 "추천 셋 그대로"):
## 한산 = 조총 부채 일제 사격 (보통 2단계부터 3발, 어려움 5발, 지옥 5발 두 번).

const HANSAN := preload("res://data/enemies/waegun_commander.tres")


func _volley(e: EnemyData, phase: int) -> EnemyAttackData:
	var list: Array = e.patterns if phase == 0 else (e.phases[phase - 1] as BossPhaseData).patterns
	for a: EnemyAttackData in list:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			return a
	return null


func test_hansan_volley_from_phase_two() -> void:
	assert_object(_volley(HANSAN, 0)).is_null()  # 1단계는 그대로 (배울 틈)
	for ph in HANSAN.phases.size():
		var v := _volley(HANSAN, ph + 1)
		assert_object(v).override_failure_message("단계 %d" % (ph + 1)).is_not_null()
		assert_int(v.shot_count).is_equal(3)
		assert_float(v.min_range).is_greater(0.0)  # 멀 때만 (붙으면 근접 기술)
		assert_float(v.trigger_range).is_greater(v.min_range)
		assert_int(v.damage).is_less(BigHitData.new().min_damage)  # 작은 공격 (큰 한 방 아님)


func test_hansan_volley_levels() -> void:
	var hard := BossLevels.apply(HANSAN, 1)
	var v1 := _volley(hard, 1)
	assert_int(v1.shot_count).is_equal(5)
	assert_object(v1.follow_up).is_null()
	var hell := BossLevels.apply(HANSAN, 2)
	var v2 := _volley(hell, 1)
	assert_int(v2.shot_count).is_equal(5)
	assert_object(v2.follow_up).is_not_null()  # 지옥: 한 번 더
	assert_int(v2.follow_up.shot_count).is_equal(5)
	assert_object(v2.follow_up.follow_up).is_null()
	assert_float(v2.follow_gap).is_greater_equal(BossLevels.MIN_FOLLOW_GAP)
	assert_bool(v2.chain_repeat).is_true()
	assert_int(_volley(HANSAN, 1).shot_count).is_equal(3)  # 원본 그대로
	assert_object(_volley(HANSAN, 1).follow_up).is_null()
