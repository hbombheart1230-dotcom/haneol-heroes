extends GdUnitTestSuite
## 어려움의 '하나 더' (33, HardFx): 자료의 열쇠가 진짜 기술이고, 켜지는 것은 어려움부터.


func test_keys_are_real_moves() -> void:
	var h := HardFxData.data()
	assert_object(h.shell).is_not_null()
	for key: String in h.claws.keys() + h.last_cuts.keys() + h.land_leaves.keys() + h.raise_leaves.keys():
		var parts := key.split("/")
		var d := load("res://data/enemies/%s.tres" % parts[0]) as EnemyData
		var names: Array = []
		for a: EnemyAttackData in d.patterns + ([d.boss_feel.big_beat.attack] if d.boss_feel.big_beat else []):
			names.append(BossElementFx.move_id(a))
		assert_array(names).contains([parts[1]])
	assert_int(h.claw_lines.y).is_greater(h.claw_lines.x)


func test_only_from_hard() -> void:
	var was := SkillGrowthData.mode
	SkillGrowthData.mode = 0
	assert_bool(HardFx.on()).is_false()
	SkillGrowthData.mode = 1
	assert_bool(HardFx.on()).is_true()
	SkillGrowthData.mode = was

