extends GdUnitTestSuite
## 우두머리 풀고 나오기·거리 맞추기·회피 (메인 12-08 사용자 승인): 값은 데이터, 기본은 어느 우두머리에도 안 달림 (짝으로 켬).

const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog", "myeongnyang_kurushima", "yodong_murongxi"]


func test_spacing_move_back_forward_none() -> void:
	var d := BossSpacingData.new()
	var back := BossSpacing.move(Vector2.ZERO, Vector2(80, 0), d)
	assert_vector(back[0]).is_equal(Vector2.LEFT)
	assert_float(back[1]).is_equal(d.back_px)
	var fwd := BossSpacing.move(Vector2.ZERO, Vector2(500, 0), d)
	assert_vector(fwd[0]).is_equal(Vector2.RIGHT)
	assert_float(fwd[1]).is_equal(500.0 - d.keep)
	assert_array(BossSpacing.move(Vector2.ZERO, Vector2(250, 0), d)).is_empty()
	assert_float(BossSpacing.move(Vector2.ZERO, Vector2(2000, 0), d)[1]).is_equal(d.max_px)


func test_mode_values_and_normal_light() -> void:
	var a := BossBreakoutData.new()
	assert_float(BossBreakoutData.at(a.need_by_mode, 0)).is_greater(BossBreakoutData.at(a.need_by_mode, 2))
	assert_float(BossBreakoutData.at(a.need_by_mode, 9)).is_equal(a.need_by_mode[a.need_by_mode.size() - 1])
	assert_float(BossBreakoutData.at(BossSpacingData.new().every_by_mode, 0)).is_equal(0.0)  # 보통은 거리 맞추기 안 함
	assert_float(BossBreakoutData.at(BossEvadeData.new().chance_by_mode, 0)).is_equal(0.0)  # 회피는 어려움부터
	assert_float(a.windup).is_greater(0.0)


func test_not_attached_by_default() -> void:
	for b in BOSSES:
		var path := "res://data/enemies/%s.tres" % b
		if not ResourceLoader.exists(path):
			continue
		var f := (load(path) as EnemyData).boss_feel
		assert_object(f.breakout).override_failure_message(b).is_null()
		assert_object(f.spacing).override_failure_message(b).is_null()
		assert_object(f.evade).override_failure_message(b).is_null()
