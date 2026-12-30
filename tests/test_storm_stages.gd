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
	d.stage_reach = PackedFloat32Array([360, 410, 490, 620, 720])
	d.stage_deg = PackedFloat32Array([100, 90, 82, 80, 78])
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


## 영웅 자료 (사용자 12-29 "훨씬 앞으로 나가게", 12-30 "칼바람 최종 폭을 넓혀줘"): 앞 길이 360 → 720, 셋째 장부터 크게 뛴다 (보통은 석 장까지). 각은 장마다 좁아지지 않아 영웅 가까이도, 끝의 옆 폭도 안 줄어든다.
func test_hero_table_reaches_much_further_from_the_third_card() -> void:
	var d := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	assert_array(Array(d.stage_reach)).is_equal([360.0, 410.0, 490.0, 620.0, 720.0])
	assert_array(Array(d.stage_deg)).is_equal([100.0, 100.0, 100.0, 104.0, 110.0])
	assert_float(d.range_end).is_equal(720.0)
	assert_float(d.stage_reach[3] - d.stage_reach[2]).is_greater_equal(100.0)
	var was := 0.0
	for i in 5:
		var w := 2.0 * d.stage_reach[i] * sin(deg_to_rad(d.stage_deg[i]) * 0.5)  # 끝의 옆 폭
		assert_float(w).override_failure_message("옆 폭 단계 %d" % i).is_greater(was)
		was = w
		if i > 0:
			assert_float(d.stage_reach[i]).is_greater(d.stage_reach[i - 1])  # 앞 길이는 매 장 커진다
			assert_float(d.stage_deg[i]).is_greater_equal(d.stage_deg[i - 1])


## 긴 칼바람은 넓게가 넓어져도 폭이 그대로다 (38): 3장·4장 모두 예전 각 80·78도 × 0.29. 번지는 바람은 보통보다 뚜렷이 넓되 등 뒤로 안 감는다.
func test_the_long_wind_keeps_its_width_and_the_spread_stays_in_front() -> void:
	var base := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	for stage: int in [3, 4]:
		var d := base.duplicate() as BladeStormSkill
		d.vfx_level = SkillRows.level_for(stage, 0)
		var plain := BladeStormStages.apply(d).cone_deg
		d.cone_k = 0.29
		assert_float(BladeStormStages.apply(d).cone_deg).is_equal_approx([80.0, 78.0][stage - 3] * 0.29, 0.01)
		d.cone_k = 1.0
		var pool := load("res://data/upgrades/yi_sun_sin_major.tres") as UpgradePool
		for u: UpgradeDef in pool.upgrades:
			for m: StatMod in u.chosen_mods:
				if u.id == &"major_triple" and m.property == &"cone_add":
					d.cone_add = m.value
		assert_float(BladeStormStages.apply(d).cone_deg).is_between(plain + 40.0, 160.0)


## 줄은 넓게 한 장마다 하나 더 (5 → 9), 줄의 옆 폭은 닿는 끝만큼 길어지고 (사용자 12-29) 띠 두께는 px (닿는 끝을 안 따라가 ×1.15 안).
func test_rows_add_one_per_stage_longer_but_not_thicker() -> void:
	var base := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	var last := 0.0
	var thick0 := 0.0
	for stage in 5:
		var d := base.duplicate() as BladeStormSkill
		d.vfx_level = SkillRows.level_for(stage, 0)
		var c := BladeStormStages.apply(d)
		var l := c.look.crescent
		var r := YiCrescentFx.rows(c, 18)
		assert_int(r).is_equal(5 + mini(stage, SkillRows.full()) if stage < SkillRows.full() else r)  # 완성 칸은 다 찬 줄 수
		var row := YiCrescentFx._row(c, l, Vector2.ZERO, Vector2.RIGHT, r - 1, r)
		var chord: float = (row[0] - row[1]).length()
		if stage == 0:
			thick0 = row[2]
		assert_float(chord).override_failure_message("끝 줄 옆 폭 단계 %d" % stage).is_greater(last)
		last = chord
		assert_float(row[2] / thick0).override_failure_message("띠 두께 단계 %d" % stage).is_between(0.99, 1.16)
		assert_float(row[2]).is_between(95.0, 120.0)  # 맨 앞 줄 100px × 장 ×1.15까지


## 옆 칼질은 가장 좁은 부채 (82도) 안에 든다.
func test_side_cuts_stay_inside_the_narrowest_fan() -> void:
	var d := BladeStormSkill.new()
	d.side_cuts = 2
	d.cone_deg = 82.0
	for k in 1:
		var a := d.side_dir(Vector2.RIGHT, k)
		assert_float(absf(rad_to_deg(a.angle())) + d.side_deg * 0.5).is_less_equal(41.0 + 0.01)
