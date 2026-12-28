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
		var tail := c.follow_up
		assert_float(tail.miss_recovery).is_greater_equal(1.6)  # 다 피하면 때릴 틈
		assert_bool(tail.counter_cue).is_true()  # 셋째 타에 있던 반격 신호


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
			var rec := a.miss_recovery if a.miss_recovery > 0.0 else a.recovery
			t += maxf(rec, a.follow_gap) if a.follow_up else maxf(rec, a.cooldown)
			a = a.follow_up
	assert_float(cuts / 5.0).is_between(3.5, 7.0)
	assert_int(seen.size()).is_greater_equal(3)


## 쉬는 동안에는 빠졌다 다시 들어올 때(BossReentry)도 칼을 고르지 않는다: 긴 창이 남는다.
## 물러났다 다시 들어올 때(BossReentry.enter)도 쉬는 칼을 고르지 않는다. 다 쉬었으면 고른다.
func test_reentry_also_rests_the_cut() -> void:
	var cut := _cut(_at(0).patterns).duplicate() as EnemyAttackData
	cut.leap = true  # 들어오는 기술로 뽑히게 (쉬는지만 본다)
	cut.trigger_range = 900.0
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	add_child(sp)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load(OSHI)
	sp.add_child(e)
	e.set_physics_process(false)
	e.target = p
	p.global_position = e.global_position + Vector2(0, 200)
	var a := e.attack
	for late: bool in [false, true]:
		a.data = EnemyAttackData.new()
		a.patterns = [cut] as Array[EnemyAttackData]
		a.state = EnemyAttack.State.READY
		a.hold_left = 0.0
		a.used_at = {CUT: 10.0}
		a.age = 22.5 if late else 15.0
		BossReentry.enter(e, BossReentry.data())
		assert_bool(a.data == cut).override_failure_message("다 쉼 %s" % late).is_equal(late)


func test_other_bosses_have_no_pick_rule() -> void:
	for f: String in ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "yodong_murongxi", "jurchen_chieftain",
			"four_garrisons_chief", "tsushima_pirate_chief", "cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]:
		assert_bool(BossLevels._has_pick_rule(load("res://data/enemies/%s.tres" % f))).override_failure_message(f).is_false()


## 어려움: 내닫기를 읽혀도 칼 이어치기의 예고는 0.65초 밑으로 줄지 않는다. 지옥·창·다른 대장은 틀 바닥 그대로.
func test_hard_read_floor_is_only_for_the_cut_links() -> void:
	for list: Array in _lists(_at(1)):
		for head: EnemyAttackData in list:
			var a := head.follow_up
			while a:
				assert_float(a.read_tell(1)).is_equal_approx(0.65 if a.move_name == CUT else 0.0, 0.001)
				assert_float(a.read_tell(0)).is_equal(0.0)
				assert_float(a.read_tell(2)).is_equal(0.0)
				a = a.follow_up


## 게임의 읽기(BossFrameRead.aim)를 그대로 부른다: 내닫은 영웅에게 둘째 칼.
func test_read_links_on_hard_and_hell() -> void:
	for level: int in [1, 2]:
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		add_child(p)
		p.set_physics_process(false)
		p.global_position = Vector2(0, 120)
		var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
		e.data = _at(level)
		var sp: EnemySpawner = auto_free(EnemySpawner.new())
		add_child(sp)
		sp.add_child(e)
		e.set_physics_process(false)
		e.target = p
		e.difficulty_mode = level
		e.attack.data = _cut(e.data.patterns).follow_up
		assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()
		e.attack._chain_hit = true
		p.request_dash(Vector2.RIGHT)
		p._dash_time_left = 0.0
		BossFrameRead.aim(e)
		assert_float(e.attack._windup_total).override_failure_message("난이도 %d" % level).is_equal_approx(0.65 if level == 1 else 0.45, 0.01)
