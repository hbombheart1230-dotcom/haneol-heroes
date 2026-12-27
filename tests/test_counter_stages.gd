extends GdUnitTestSuite
## 울돌목 넓게 장 수마다 닿는 끝 (32, 사용자 24판 크기): 229 → 377, 칼바람처럼 성장·한계 뒤에 덮는다.

var _old_mode := 0


func before_test() -> void:
	_old_mode = SkillGrowthData.mode
	SkillGrowthData.mode = -1  # 가장 어려운 쪽(넓게 4장까지): 앞 시험이 난이도를 바꿔 두어도 같은 값


func after_test() -> void:
	SkillGrowthData.mode = _old_mode


func test_stage_table_sets_reach() -> void:
	var want := [229.0, 261.0, 297.0, 338.0, 377.0]
	for stage in SkillRows.full() + 1:  # 보통은 3장이 끝 (어려움은 4)
		var d := CounterSlashSkill.new()
		d.stage_reach = PackedFloat32Array(want)
		d.vfx_level = SkillRows.level_for(stage, 0)
		assert_float(CounterSlashSkill.staged(d).radius).is_equal_approx(want[stage], 0.01)


func test_empty_table_keeps_the_def() -> void:
	var d := CounterSlashSkill.new()
	assert_object(CounterSlashSkill.staged(d)).is_same(d)


func test_blade_fan_splits_evenly_around_the_aim() -> void:
	var s := CounterSlashSkill.new()
	s.blade_fan_deg = 120.0
	var first := CounterBlades.blade_dir(s, Vector2.RIGHT, 0, 8).angle()
	var last := CounterBlades.blade_dir(s, Vector2.RIGHT, 7, 8).angle()
	assert_float(first).is_equal_approx(-last, 0.001)
	assert_float(rad_to_deg(last - first)).is_equal_approx(105.0, 0.1)  # 8줄 ±52.5도
	assert_float(s.crowd_k).is_equal(1.0)
