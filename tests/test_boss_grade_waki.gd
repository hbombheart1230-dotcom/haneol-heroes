extends GdUnitTestSuite
## 와키 효과 등급 맞춤 (12-20 메인 '세도 돼, 맞춰'): 판정 반경 / 부채꼴 채우기 / 4단계 급 굵기 배율.


func _wind() -> BossElementSet:
	return load("res://data/vfx/element/waki_wind.tres") as BossElementSet


func test_combo_and_flag_radius_match_grade() -> void:
	var e := load("res://data/enemies/waegun_commander.tres") as EnemyData
	var combo: EnemyAttackData
	for p: EnemyAttackData in e.patterns:
		if p and p.move_name == "3연 베기":
			combo = p
			break
	assert_object(combo).is_not_null()
	assert_float(combo.radius).is_equal(240.0)  # 12-20: 200 → 240 (둘째 250, 셋째 300)
	var second := combo.follow_up
	assert_float(second.radius).is_equal(250.0)
	assert_float(second.follow_up.radius).is_equal(300.0)


func test_fan_fill_is_data_and_hero_constant_kept() -> void:
	var w := _wind()
	assert_int(w.fan_fill.size()).is_greater(0)  # 와키만 부채 옆 칸을 채움 (영웅 쪽 FAN_SIZE_K는 그대로)
	assert_float(EnemyAttackFx.FAN_SIZE_K).is_equal(1.3)
	assert_float(w.fan_fill[0]).is_between(0.3, 0.8)
	assert_object(w.fan_late).is_not_null()
	assert_int(w.fan_fill_hard.size()).is_greater(0)  # 4단계 급만 더 채움


func test_width_by_tier_four_step_heavier_only_hard() -> void:
	var w := _wind()
	for s: ElementStrokeData in [w.ring, w.gather, w.pull, w.slam]:
		assert_float(s.width_at(3)).is_equal(s.width_px)  # 보통 = 3단계 급: 그대로
		assert_float(s.width_at(4)).is_greater(s.width_px)  # 어려움·지옥 = 4단계 급: 굵기로 먹 무게
	var other := ElementStrokeData.new()
	other.width_px = 50.0
	assert_float(other.width_at(4)).is_equal(50.0)  # 다른 대장 데이터는 빈 배열 = 1배
