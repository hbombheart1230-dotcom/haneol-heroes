extends GdUnitTestSuite
## 지옥 수치 손잡이 (DifficultyStats, 사용자 2026-12-07): 보통·어려움은 손잡이 없음, 지옥 손잡이는 정예·우두머리 사본에만,
## 원본·잡몹은 그대로, 전장 줄이 기본 줄보다 먼저.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func _boss() -> EnemyData:
	return (load("res://data/stages/hansan_1592.tres") as StageTheme).boss


func _line(id: StringName, dmg: float, hp: float) -> DifficultyStatsData:
	var s := DifficultyStatsData.new()
	s.stage_id = id
	s.elite_damage_mult = dmg
	s.boss_hp_mult = hp
	return s


func test_normal_and_hard_have_no_stats() -> void:
	for d in DifficultyList.get_default().entries:
		if d.level < 2:
			assert_array(d.stats).override_failure_message(String(d.id) + " 수치 손잡이").is_empty()
			assert_object(DifficultyStats.for_stage(d.level, &"hansan_1592")).is_null()


func test_boss_copy_scaled_original_kept() -> void:
	var b := _boss()
	var hp := b.max_hp
	var a := b.attack if b.attack else b.patterns[0]
	var dmg := a.damage
	var c := DifficultyStats.scaled(b, _line(&"", 1.5, 1.3))
	assert_object(c).is_not_same(b)
	assert_int(c.max_hp).is_equal(roundi(hp * 1.3))
	assert_int(b.max_hp).is_equal(hp)
	assert_int(a.damage).is_equal(dmg)
	var ca := c.attack if b.attack else c.patterns[0]
	assert_int(ca.damage).is_equal(roundi(dmg * 1.5))
	assert_int(int(ca.get_meta(&"damage_base"))).is_equal(dmg)
	for i in b.phases.size():
		for j in b.phases[i].patterns.size():
			var p0 := b.phases[i].patterns[j]
			var p1 := c.phases[i].patterns[j]
			assert_int(p1.damage).is_equal(roundi(p0.damage * 1.5))
			if p0.follow_up:
				assert_int(p1.follow_up.damage).is_equal(roundi(p0.follow_up.damage * 1.5))


func test_grunt_and_identity_untouched() -> void:
	assert_object(DifficultyStats.scaled(SOLDIER, _line(&"", 1.5, 1.3))).is_same(SOLDIER)
	assert_object(DifficultyStats.scaled(_boss(), _line(&"", 1.0, 1.0))).is_same(_boss())
	assert_object(DifficultyStats.scaled(_boss(), null)).is_same(_boss())


func test_stage_line_before_default() -> void:
	var hell := DifficultyData.new()
	hell.level = 2
	hell.stats = [_line(&"", 1.2, 1.0), _line(&"hansan_1592", 1.5, 1.3)]
	var l := DifficultyList.new()
	l.entries = [hell]
	assert_float(DifficultyStats.for_stage(2, &"hansan_1592", l).elite_damage_mult).is_equal(1.5)
	assert_float(DifficultyStats.for_stage(2, &"manchuria_395", l).elite_damage_mult).is_equal(1.2)
	assert_object(DifficultyStats.for_stage(1, &"hansan_1592", l)).is_null()


## 지옥 줄 (2차 탐침 12-07): 줄마다 있는 전장 · 1.0~1.5 안 · 줄 없는 전장(노량)은 손잡이 없음.
func test_hell_lines_point_at_real_stages() -> void:
	for d in DifficultyList.get_default().entries:
		if d.level != 2:
			continue
		assert_array(d.stats).is_not_empty()
		for s: DifficultyStatsData in d.stats:
			assert_bool(ResourceLoader.exists("res://data/stages/%s.tres" % s.stage_id)).override_failure_message(String(s.stage_id)).is_true()
			assert_float(s.elite_damage_mult).is_between(1.0, 1.5)
			assert_float(s.boss_hp_mult).is_between(1.0, 1.5)
		assert_object(DifficultyStats.for_stage(2, &"hansan_1592")).is_not_null()
		assert_object(DifficultyStats.for_stage(2, &"noryang_1598")).is_null()
