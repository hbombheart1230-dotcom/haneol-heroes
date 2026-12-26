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


## 진짜로 쳐서: 졸병은 채운 만큼 한 번만 더 맞고 대장은 그대로.
func test_the_fill_lands_once_on_soldiers_only() -> void:
	SkillGrowthData.mode = 0
	var got := []
	for fill: bool in [false, true]:
		enemies.clear()
		var rb := _build(GW, {&"quake_wide": 1})
		var s := SkillGrowthData.get_default().scaled_def(rb.hero.kit.tap as SkillDef).duplicate() as QuakeSkill
		if not fill:
			s.crowd_fill = PackedFloat32Array()
		ctx.skill = s
		var foes := [_foe(Vector2(90, 0), SOLDIER), _foe(Vector2(-90, 0), BOSS)]
		var hp := foes.map(func(e: Enemy) -> int: return e.health.current)
		var run := s.cast(ctx, 1.0)
		for i in 90:
			await get_tree().physics_frame
			if run and not run.finished:
				run.tick(1.0 / 60.0)
		got.append([hp[0] - foes[0].health.current, hp[1] - foes[1].health.current])
	assert_int(got[0][0]).is_greater(0)
	assert_float(float(got[1][0]) / got[0][0]).is_between(1.05, 1.19)
	assert_int(got[1][1]).is_equal(got[0][1])


func _foe_of(d: EnemyData) -> Enemy:
	return _foe(Vector2(90, 0), d)
