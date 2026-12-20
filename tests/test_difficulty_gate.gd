extends GdUnitTestSuite
## 난이도 문 한 곳 (12-20): 지옥 전용(min_mode 2)이 어려움에 새지 않는다 — 데이터 전체·우두머리 지옥 수·단계 문.


func test_gate_rules() -> void:
	assert_bool(DifficultyGate.hell(DifficultyGate.HARD)).is_false()
	assert_bool(DifficultyGate.hell(DifficultyGate.HELL)).is_true()
	assert_bool(DifficultyGate.level_ok(-1, 6)).is_false()
	assert_bool(DifficultyGate.level_ok(2, 1)).is_false()
	assert_bool(DifficultyGate.level_ok(2, 2)).is_true()
	for g in [-1, 0, 1, 3]:
		for lv in range(0, 6):
			assert_bool(EnemyAIData.on(g, lv)).is_equal(DifficultyGate.level_ok(g, lv))  # 순환 때문에 둔 사본이 같은 규칙


func test_hell_traits_never_on_hard_at_any_level_or_wave() -> void:
	var hell := 0
	for f in _traits():
		var t := load(f) as EnemyTraitData
		if t == null or t.min_mode < DifficultyGate.HELL:
			continue
		hell += 1
		for level in range(0, 9):
			for wave in [0, 1, 6, 99]:
				assert_bool(DifficultyGate.trait_on(t, level, wave, DifficultyGate.HARD)).override_failure_message("%s 어려움 level %d wave %d" % [f, level, wave]).is_false()
				assert_bool(DifficultyGate.trait_on(t, level, wave, DifficultyGate.NORMAL)).is_false()
		assert_bool(DifficultyGate.trait_on(t, 8, 1, DifficultyGate.HELL)).override_failure_message(f).is_true()
	assert_int(hell).is_greater_equal(2)  # v05 방패 벽·장판 피하기 (예전 hell_only)


func test_enemy_data_list_uses_the_gate() -> void:
	var t := EnemyTraitData.new()
	t.min_level = 1
	t.min_mode = DifficultyGate.HELL
	var list: Array[EnemyTraitData] = [t]
	assert_int(EnemyData.pick_traits(list, 6, 1, DifficultyGate.HARD).size()).is_equal(0)
	assert_int(EnemyData.pick_traits(list, 6, 1, DifficultyGate.HELL).size()).is_equal(1)


func _traits() -> PackedStringArray:
	var out := PackedStringArray()
	var stack := ["res://data/enemies"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			stack.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".tres") and FileAccess.get_file_as_string(d.path_join(f)).contains("enemy_trait_data.gd"):
				out.append(d.path_join(f))
	return out
