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


func test_upper_brush_table() -> void:
	var h := HardFxData.data()
	for set_name: String in h.upper_elite:
		assert_bool(ResourceLoader.exists("res://data/vfx/enemy/%s.tres" % set_name)).is_true()
		assert_object(h.upper_elite[set_name] as BladeCutData).is_not_null()
	for element_name: String in h.upper_mid:
		assert_bool(ResourceLoader.exists("res://data/vfx/element/%s.tres" % element_name)).is_true()
		var r: Resource = h.upper_mid[element_name]
		assert_bool(r is BladeCutData or r is BossElementSet).is_true()
	var elite := load("res://data/enemies/jurchen_elite_captain.tres") as EnemyData
	assert_object(HardFx.upper_of(h, elite, null)).is_not_null()
	var mid := load("res://data/enemies/cc2_mantis.tres") as EnemyData
	assert_object(HardFx.upper_of(h, mid, load("res://data/vfx/element/jungnim_leaves.tres") as BossElementSet)).is_instanceof(BladeCutData)
	var boss := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	assert_object(HardFx.upper_of(h, boss, load("res://data/vfx/element/jungnim_leaves.tres") as BossElementSet)).is_null()
