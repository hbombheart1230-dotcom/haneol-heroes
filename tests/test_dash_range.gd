extends CardsV4Rig
## 벽력돌파 길 폭 (12-26): 넓게 0~4장 = 97 / 110 / 125 / 142 / 160. 대장이 받는 피해는 그대로, 졸병만 soldier_fill만큼 채운다.


func test_each_card_widens_the_path() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var g := SkillGrowthData.get_default()
	for k in 5:
		var s := g.scaled_def(_build(GW, {&"trail_wide": k} if k > 0 else {}).hero.kit.dash as SkillDef) as ThunderTrailSkill
		assert_float(s.width).override_failure_message("넓게 %d장 %.1f" % [k, s.width]).is_equal_approx([97.0, 110.0, 125.0, 142.0, 160.0][k], 0.6)
		assert_float(s.field_wide()).is_equal([97.0, 126.0, 163.0, 212.0, 275.0][k])  # 감전 지대는 31 그대로


func test_the_fill_goes_to_soldiers_only() -> void:
	SkillGrowthData.mode = 0
	var got := []
	for fill: bool in [false, true]:
		enemies.clear()
		var s := SkillGrowthData.get_default().scaled_def(_build(GW, {&"trail_wide": 3}).hero.kit.dash as SkillDef).duplicate() as ThunderTrailSkill
		if not fill:
			s.soldier_fill = PackedFloat32Array()
		ctx.skill = s
		player.facing = Vector2.RIGHT
		var foes := [_foe(Vector2(-60, 0), SOLDIER), _foe(Vector2(-120, 0), BOSS)]
		var run := s.cast(ctx, 0.0)
		for i in 120:
			await get_tree().physics_frame
			if run and not run.finished:
				run.tick(1.0 / 60.0)
		got.append(foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"raw"))))
	assert_int(got[0][0]).is_greater(0)
	assert_float(float(got[1][0]) / got[0][0]).is_between(1.02, 1.08)  # 셋째 장 1.03 (타마다 반올림)
	assert_int(got[0][1]).is_greater(0)
	assert_int(got[1][1]).is_equal(got[0][1])


## 장마다 떼 피해가 앞 장보다 약해지지 않는다 (메인 12-27, 0.97 위). 전에는 장마다 3%씩 키우려 채움을 1.35까지 올렸는데 31의 1.3배가 되었다. 떼는 졸병 열둘, 씨앗 열둘.
@warning_ignore("unused_parameter")
func test_no_card_hurts_a_crowd_less(timeout := 900000) -> void:
	var lib := preload("res://tests/card_damage_lib.gd")
	var out := []
	for k in 5:
		var sum := 0.0
		for sd: int in lib.SEEDS:
			sum += (await lib.one(self, "gwanggaeto", 1, "dash", k, 0, "떼", sd))[0]
		out.append(sum / lib.SEEDS.size())
	BossSim.reset_globals()
	print("[form-dmg] 벽력돌파 넓게 0~4장 떼 %s" % [out])
	for k in range(1, 5):
		assert_float(out[k]).override_failure_message("넓게 %d장 %.1f, 앞 장 %.1f" % [k, out[k], out[k - 1]]).is_greater(out[k - 1] * 0.97)
