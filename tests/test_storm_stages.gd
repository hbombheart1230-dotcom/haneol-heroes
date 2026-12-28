extends GdUnitTestSuite
## 칼바람 넓게 장 수마다 닿는 끝·각 (32): 앞으로 넓어지고 각은 좁아진다.

var _old_mode := 0


func before_test() -> void:
	_old_mode = SkillGrowthData.mode
	SkillGrowthData.mode = -1  # 가장 어려운 쪽(넓게 4장까지): 앞 시험이 난이도를 바꿔 두어도 같은 값


func after_test() -> void:
	SkillGrowthData.mode = _old_mode


func _def() -> BladeStormSkill:
	var d := BladeStormSkill.new()
	d.stage_reach = PackedFloat32Array([360, 400, 445, 490, 540])
	d.stage_deg = PackedFloat32Array([100, 95, 90, 86, 82])
	return d


func test_stage_table_sets_reach_and_angle() -> void:
	for stage in 5:
		var d := _def()
		d.vfx_level = SkillRows.level_for(stage, 0)
		var c := BladeStormStages.apply(d)
		assert_float(c.radius).is_equal_approx(d.stage_reach[stage], 0.01)
		assert_float(c.cone_deg).is_equal_approx(d.stage_deg[stage], 0.01)


func test_empty_table_keeps_the_def() -> void:
	var d := BladeStormSkill.new()
	assert_object(BladeStormStages.apply(d)).is_same(d)


func test_side_cuts_stay_inside_the_cone() -> void:
	var d := _def()
	d.cone_deg = 130.0
	var a := d.side_dir(Vector2.RIGHT, 0)
	assert_float(absf(rad_to_deg(a.angle())) + d.side_deg * 0.5).is_less_equal(65.0 + 0.01)


func test_damage_fill_by_wide_stage() -> void:
	var want := [1.0, 1.1, 1.2, 1.25, 1.3]
	for stage in 5:
		var d := _def()
		d.min_damage = 100
		d.max_damage = 200
		d.stage_dmg_k = PackedFloat32Array(want)
		d.done_dmg_k = 1.1
		d.vfx_level = SkillRows.level_for(stage, 0)
		var c := BladeStormStages.apply(d)
		assert_int(c.max_damage).is_equal(roundi(200 * want[stage]))
	var done := _def()
	done.max_damage = 200
	done.side_cuts = 8  # 변형을 고른 뒤
	done.stage_dmg_k = PackedFloat32Array(want)
	done.done_dmg_k = 1.1
	done.vfx_level = SkillRows.level_for(SkillRows.full(), SkillRows.full())
	assert_int(BladeStormStages.apply(done).max_damage).is_equal(220)
	done.side_cuts = 0  # 다 찼지만 변형을 고르기 전: 장 수의 몫 그대로
	assert_int(BladeStormStages.apply(done).max_damage).is_equal(roundi(200 * want[SkillRows.full()]))


func test_crowd_fill_only_when_done_and_only_soldiers() -> void:
	var d := _def()
	d.done_crowd_k = 1.08
	d.side_cuts = 8
	d.vfx_level = SkillRows.level_for(SkillRows.full(), SkillRows.full())
	var c := BladeStormStages.apply(d)
	assert_float(c.crowd_k).is_equal_approx(1.08, 0.001)
	var half := _def()
	half.done_crowd_k = 1.08
	half.vfx_level = SkillRows.level_for(SkillRows.full(), 0)
	assert_float(BladeStormStages.apply(half).crowd_k).is_equal_approx(1.0, 0.001)


func test_stage_crowd_fill_grows_with_wide_rows() -> void:
	var d := _def()
	d.stage_crowd_k = PackedFloat32Array([1.0, 1.0, 1.05, 1.12, 1.12])
	d.vfx_level = SkillRows.level_for(2, 0)
	assert_float(BladeStormStages.apply(d).crowd_k).is_equal_approx(1.05, 0.001)
	d.vfx_level = SkillRows.level_for(0, 0)
	assert_float(BladeStormStages.apply(d).crowd_k).is_equal_approx(1.0, 0.001)


func test_side_cuts_stop_at_340_even_when_the_fan_reaches_further() -> void:
	var d := BladeStormSkill.new()
	assert_float(d.side_reach_max).is_equal(340.0)
	d.radius = 450.0
	assert_float(d._side_look().radius).is_equal_approx(340.0 * d.side_out, 0.01)


## 영웅 자료: 0장부터 앞으로 길게 (12-27 사용자 '칼바람 앞으로 늘리기'): 0장 360/100도 → 4장 540/82도 (사용자 12-27 ㉡), 부채 넓이(반경² × 각)는 전 표의 0.9~0.96배, 모자란 몫은 칼 피해 배율이 채운다.
func test_hero_table_is_long_from_stage_zero_with_the_same_area() -> void:
	var d := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	assert_array(Array(d.stage_reach)).is_equal([360.0, 400.0, 445.0, 490.0, 540.0])
	assert_array(Array(d.stage_deg)).is_equal([100.0, 95.0, 90.0, 86.0, 82.0])
	assert_float(d.range_end).is_equal(540.0)
	var old_reach := [261.0, 300.0, 345.0, 395.0, 450.0]
	var old_deg := [200.0, 180.0, 160.0, 145.0, 130.0]
	for i in 5:
		var area: float = d.stage_reach[i] * d.stage_reach[i] * d.stage_deg[i]
		var was: float = old_reach[i] * old_reach[i] * old_deg[i]
		assert_float(area / was).override_failure_message("넓이 단계 %d" % i).is_between(0.9, 0.96)
		assert_float(area / was * d.stage_dmg_k[i] / [1.0, 1.1, 1.2, 1.25, 1.3][i]).override_failure_message("피해 채움 %d" % i).is_between(0.97, 1.10)  # 12-27: 앞 떼 견줌(32의 1.0)에 맞춰 +5% (대장 상한 1.15 안)


## 옆 칼질은 가장 좁은 부채 (82도) 안에 든다.
func test_side_cuts_stay_inside_the_narrowest_fan() -> void:
	var d := BladeStormSkill.new()
	d.side_cuts = 2
	d.cone_deg = 82.0
	for k in 1:
		var a := d.side_dir(Vector2.RIGHT, k)
		assert_float(absf(rad_to_deg(a.angle())) + d.side_deg * 0.5).is_less_equal(41.0 + 0.01)
