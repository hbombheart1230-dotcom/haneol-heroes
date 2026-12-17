extends GdUnitTestSuite
## 대장 압박 시험 (12-17 사용자 "적장들이 와키랑 시마즈 빼곤 다 그냥 샌드백"): 모용희·소다 와키식 설정 묶음,
## 와키 군기 멀리 여럿, 필살 피한 뒤 그로기 조건 (가 받아치기 · 나 딱 맞춰). 모두 시험판 스위치 — 기본은 지금 그대로.


func after_test() -> void:
	OS.set_environment("HH_BOSS_MODE", "")


func test_press_sets_exist_and_default_to_now() -> void:
	for id: StringName in [&"yodong_murongxi", &"tsushima_pirate_chief"]:
		var s := BossModePick.set_for(id)
		assert_object(s).override_failure_message(String(id)).is_not_null()
		assert_str(String(s.pick.id)).is_equal("now")
		assert_int(s.modes.size()).is_greater_equal(2)
	assert_str(String(BossModePick.set_for(&"waegun_commander").boss_id)).is_equal("waegun_commander")
	assert_object(BossModePick.set_for(&"cc_frog")).is_null()


func test_press_mode_turns_off_the_gauge_check_and_turns_on_dodge() -> void:
	OS.set_environment("HH_BOSS_MODE", "press")
	for p: String in ["res://data/enemies/yodong_murongxi.tres", "res://data/enemies/tsushima_pirate_chief.tres"]:
		var e := load(p) as EnemyData
		var c := BossModePick.apply(e)
		assert_bool(c != e).override_failure_message(p).is_true()
		var f := c.boss_feel.frame
		assert_float(f.check_time).override_failure_message(p).is_equal(0.0)
		assert_bool(f.pilsal_dodge).override_failure_message(p).is_true()
		assert_float(c.move_speed).is_greater(e.move_speed)
		assert_float(f.pilsal_reaim_at).is_greater(0.0)
		assert_object(c.attack).is_same(e.attack)  # 공격·졸개 그대로 (빼지 않음)
	OS.set_environment("HH_BOSS_MODE", "")
	var e2 := load("res://data/enemies/yodong_murongxi.tres") as EnemyData
	assert_object(BossModePick.apply(e2)).is_same(e2)  # 기본 = 지금 그대로


func test_far_flags_spread_around_and_start_away_from_the_boss() -> void:
	var c := Vector2(0, 0)
	var boss := Vector2(0, -200)
	var pts := BossFlagFar.points(c, boss, 380.0, 3)
	assert_int(pts.size()).is_equal(3)
	assert_vector(pts[0]).is_equal_approx(Vector2(0, 380), Vector2(0.01, 0.01))  # 첫째는 우두머리 반대쪽
	for i in 3:
		assert_float(pts[i].distance_to(c)).is_equal_approx(380.0, 0.01)
		assert_float(pts[i].distance_to(pts[(i + 1) % 3])).is_greater(600.0)


func test_groggy_after_dodge_by_choice() -> void:
	assert_int(BossPilsalDodge.groggy_after_dodge(0, 0.5, 0.22)).is_equal(0)  # 지금: 피하면 곧장
	assert_int(BossPilsalDodge.groggy_after_dodge(1, 0.05, 0.22)).is_equal(1)  # 가: 받아치기 창
	assert_int(BossPilsalDodge.groggy_after_dodge(2, 0.08, 0.12)).is_equal(0)  # 나: 딱 맞춤
	assert_int(BossPilsalDodge.groggy_after_dodge(2, 0.2, 0.12)).is_equal(-1)  # 나: 일찍 — 살기만


func test_switches_are_listed_and_default_to_now() -> void:
	var want := {"boss_press_yodong_murongxi": 3, "boss_press_tsushima_pirate_chief": 3, "boss_answer_noryang_shimazu": 2, "boss_answer_silla_relief_chief": 2, "boss_answer_myeongnyang_kurushima": 2}
	var seen := 0
	for it in TestToggles.items():
		var id := String(it.get("id", ""))
		if want.has(id):
			seen += 1
			assert_int((it["names"] as Array).size()).override_failure_message(id).is_equal(int(want[id]))
			assert_int(int(it.get("default", -1))).override_failure_message(id).is_equal(0)
	assert_int(seen).is_equal(5)
	var f := load("res://data/combat/boss_frame_vfast.tres") as BossFrameData
	assert_float(f.flag_far_px).is_greater_equal(380.0)  # 12-17 결정 (스위치 없이 기본): 멀리 군기 · 체력 ×1
	assert_float(f.flag_hp_mult).is_less_equal(1.0)  # 12-17 '오키': 보통 넉넉히 (필살 모으는 동안 셋을 다 꺾을 수 있게)
	assert_bool(f.flag_powers_pilsal).is_true()  # 12-17 '오키': 군기 = 필살의 힘, 마지막 칼 반드시 맞음 (돌진 띠 밖으로 내닫기만 살 길)
	assert_int(f.pilsal_groggy_need).is_equal(0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.CHARGE)
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.BANNERS)
	assert_int((f.flag as BossFlagData).guide_style).is_equal(2)  # 12-17 사용자 고름: 바람 자국
	for it in TestToggles.items():
		assert_str(String(it.get("id", ""))).is_not_equal("waki_flags")


## 12-17 '안 보임': 화면 밖 군기 화살표는 화면 가장자리, 군기 쪽에.
func test_flag_guide_edge_point() -> void:
	var r := Rect2(-100, -200, 200, 400)
	assert_vector(BossFlagGuide.edge_point(r, Vector2.ZERO, Vector2(500, 0))).is_equal(Vector2(100, 0))
	assert_vector(BossFlagGuide.edge_point(r, Vector2.ZERO, Vector2(0, -900))).is_equal(Vector2(0, -200))
	assert_vector(BossFlagGuide.edge_point(r, Vector2.ZERO, Vector2(50, 50))).is_equal(Vector2(50, 50))  # 안이면 그 자리
	var c := BossFlagGuide.edge_point(r, Vector2.ZERO, Vector2(400, 400))
	assert_float(c.x).is_equal_approx(100.0, 0.01)
	assert_float(c.y).is_equal_approx(100.0, 0.01)
