extends GdUnitTestSuite
## 오시와케 보통: 칼 베기는 두 번까지 잇고, 다른 기술을 거친 뒤에야 다시 낸다 (12-28, 칼이 분당 9.2번). 어려움·지옥은 그대로.

const OSHI := "res://data/enemies/silla_relief_chief.tres"
const CUT := "칼 베기"


func _at(level: int) -> EnemyData:
	return BossLevels.apply(load(OSHI) as EnemyData, level)


func _lists(d: EnemyData) -> Array:
	var out: Array = [d.patterns]
	for ph in d.phases:
		out.append(ph.patterns)
	return out


func _cut(list: Array) -> EnemyAttackData:
	return list.filter(func(a: EnemyAttackData) -> bool: return a.move_name == CUT)[0]


func _links(a: EnemyAttackData) -> int:
	var n := 0
	while a:
		n += 1
		a = a.follow_up
	return n


func test_normal_links_two_cuts_and_rests_them() -> void:
	for list: Array in _lists(_at(0)):
		var c := _cut(list)
		assert_int(_links(c)).is_equal(2)
		assert_float(c.reuse_after).is_greater(8.0)
		assert_float(c.follow_up.reuse_after).is_equal(c.reuse_after)
		assert_int(list.size()).is_equal(4)


## 보통에서만 따로 쓰는 긴 창은 양옆 띠가 없다 (내닫기 한 번으로 옆으로 피할 수 있게).
func test_solo_spear_has_no_side_bands() -> void:
	var d := _at(0)
	var s: EnemyAttackData = d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.pick_max_level == 0)[0]
	assert_object(BossMark.flanks_for(d.boss_feel, s)).is_null()


func test_hard_and_hell_stay() -> void:
	for level: int in [1, 2]:
		for list: Array in _lists(_at(level)):
			var c := _cut(list)
			assert_int(_links(c)).is_equal(3)
			assert_float(c.reuse_after).is_equal(0.0)
			assert_float(c.follow_up.reuse_after).is_equal(0.0)
			assert_int(list.size()).is_equal(3)


## 가까이 붙은 싸움 5분: 칼 묶음 사이에 다른 기술이 둘 이상, 칼 타는 분당 6번 밑.
func test_cuts_are_spread_out_in_a_close_fight() -> void:
	var list := _at(0).patterns
	var used := {}
	var t := 0.0
	var last := -1
	var since := 99
	var cuts := 0
	var seen := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while t < 300.0:
		var a := BossPatternPicker.pick(list, last, 150.0, rng.randf(), used, t)
		seen[BossPatternPicker.key_of(a)] = true
		if a.move_name == CUT:
			assert_int(since).is_greater_equal(2)
			since = 0
		else:
			since += 1
		while a:  # 피했다고 보고 끝까지 잇는다
			t += a.windup
			cuts += int(a.move_name == CUT)
			last = BossPatternPicker.shape_of(a)
			if a.reuse_after > 0.0:
				used[BossPatternPicker.key_of(a)] = t
			t += maxf(a.recovery, a.follow_gap) if a.follow_up else maxf(a.recovery, a.cooldown)
			a = a.follow_up
	assert_float(cuts / 5.0).is_between(3.5, 7.0)
	assert_int(seen.size()).is_greater_equal(3)


func test_other_bosses_have_no_pick_rule() -> void:
	for f: String in ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "yodong_murongxi", "jurchen_chieftain",
			"four_garrisons_chief", "tsushima_pirate_chief", "cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]:
		assert_bool(BossLevels._has_pick_rule(load("res://data/enemies/%s.tres" % f))).override_failure_message(f).is_false()
