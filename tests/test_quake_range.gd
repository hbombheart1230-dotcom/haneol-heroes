extends CardsV4Rig
## 뇌진격 범위 (12-26): 넓게 0~4장 = 158 / 175 / 200 / 234 / 261. 대장이 받는 피해는 그대로, 좁아진 만큼 덜 걸리는 졸병 피해만 조금 채운다.

const WANT := [158.0, 175.0, 200.0, 234.0, 261.0]


func test_each_card_opens_the_quake_to_its_radius() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var g := SkillGrowthData.get_default()
	var boss := _foe_of(BOSS)
	var grunt := _foe_of(SOLDIER)
	for k in WANT.size():
		var s := g.scaled_def(_build(GW, {&"quake_wide": k} if k > 0 else {}).hero.kit.tap as SkillDef) as QuakeSkill
		assert_float(s.radius).override_failure_message("넓게 %d장 %.1f" % [k, s.radius]).is_equal_approx(WANT[k], 0.6)
		assert_int(s.damage).is_equal(33)
		assert_float(s.fill_of(boss)).is_equal(1.0)
		assert_float(s.fill_of(grunt)).is_equal_approx(s.crowd_fill[k], 0.001)


func _foe_of(d: EnemyData) -> Enemy:
	return _foe(Vector2(90, 0), d)
