extends GdUnitTestSuite
## 갈래 고유 규칙 (사용자 12-14 '다'): 잠긴 갈래만 켜짐, 순신 물결 = 물살 (졸병만 미끄러짐), 칼 = 칼자국 (쌓였다 터짐).

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const TIDE := preload("res://data/upgrades/branch_rules/yi_sun_sin_tide.tres")
const CUT := preload("res://data/upgrades/branch_rules/yi_sun_sin_cut.tres")

var rules: UpgradeFormsData
var keep := {}
var player: Player
var now := 100.0


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"rules_on": rules.rules_on, "lock_on": rules.lock_on, "lock_at": rules.lock_at, "rule_at": rules.rule_at}
	rules.rules_on = true
	rules.lock_on = true
	rules.lock_at = 3
	rules.rule_at = 3
	SynergyState.reset()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])
	SynergyState.reset()
	EnemyAttack.clock = Callable()
	for c in get_children():
		if c is EnemyFling:
			remove_child(c)
			c.free()


func _enemy(data: EnemyData = SOLDIER, pos := Vector2(120, 0)) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	return e


func _ctx(skill_id: StringName) -> SkillContext:
	var c := SkillContext.new()
	c.player = player
	c.hit_stop_enabled = false
	c.skill = SkillDef.new()
	c.skill.id = skill_id
	return c


func _wave3() -> Dictionary:
	return {&"pado_more": 1, &"pado_long": 1, &"haeil_big": 1}


func test_both_branches_carry_a_rule() -> void:
	for br in YI.upgrade_pool.branches:
		assert_object(br.rule).is_not_null()
		assert_object(br.rule.effect as BranchRule).is_not_null()
	var tide := TIDE.effect as BranchRuleTide
	var cut := CUT.effect as BranchRuleCut
	assert_array(tide.skills).contains_exactly_in_any_order([&"pado", &"haeil"])
	assert_array(cut.skills).contains_exactly_in_any_order([&"haeryong", &"counter"])


func test_rule_turns_on_only_with_lock() -> void:
	var pool := YI.upgrade_pool
	BranchRules.refresh(pool, {&"pado_more": 1, &"pado_long": 1, &"haeryong_wide": 1})
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_false()
	assert_array(BranchRules.refresh(pool, _wave3())).contains([TIDE])
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_true()
	assert_bool(SynergyState.is_active(&"yi_rule_cut")).is_false()
	assert_int(BranchRules.level_of(TIDE.effect)).is_equal(0)
	var more := _wave3()
	more[&"haeil_fast"] = 2
	BranchRules.refresh(pool, more)
	assert_int(BranchRules.level_of(TIDE.effect)).is_equal(2)
	# 잠금이 풀리면 (동점) 꺼진다
	BranchRules.refresh(pool, {&"pado_more": 1, &"pado_long": 1, &"haeil_big": 1, &"haeryong_wide": 3})
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_false()


func test_switch_off_and_lock_off() -> void:
	rules.rules_on = false
	BranchRules.refresh(YI.upgrade_pool, _wave3())
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_false()
	rules.rules_on = true
	rules.lock_on = false  # 잠금 끈 판: 일반 패 rule_at장 이상이면 둘 다
	BranchRules.refresh(YI.upgrade_pool, {&"pado_more": 1, &"pado_long": 1, &"haeil_big": 1, &"haeryong_wide": 3})
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_true()
	assert_bool(SynergyState.is_active(&"yi_rule_cut")).is_true()
	SynergyState.reset()
	assert_bool(SynergyState.is_active(&"yi_rule_tide")).is_false()
	assert_int(BranchRules.level_of(TIDE.effect)).is_equal(0)


func test_tide_pushes_trash_once_per_cooldown() -> void:
	var tide := TIDE.effect as BranchRuleTide
	var en := _enemy()
	assert_bool(tide.push(_ctx(&"pado"), en, 20)).is_true()
	assert_bool(en.launch.active()).is_true()
	en.launch.stop()
	assert_bool(tide.push(_ctx(&"pado"), en, 20)).is_false()  # 같은 적은 cooldown 안에 다시 안 밀림
	now += tide.cooldown + 0.1
	assert_bool(tide.push(_ctx(&"pado"), en, 20)).is_true()


func test_tide_never_moves_commanders_or_bosses() -> void:
	var tide := TIDE.effect as BranchRuleTide
	var elite := SOLDIER.duplicate() as EnemyData
	elite.is_elite = true
	var heavy := SOLDIER.duplicate() as EnemyData
	heavy.super_armor = true
	var boss := SOLDIER.duplicate() as EnemyData
	boss.is_boss = true
	for d in [elite, heavy, boss]:
		var en := _enemy(d)
		assert_bool(tide.push(_ctx(&"pado"), en, 20)).is_false()
		assert_bool(en.launch.active()).is_false()


func test_tide_only_wave_skills_and_not_allies() -> void:
	SynergyState.active.append(TIDE)
	var en := _enemy()
	_ctx(&"haeryong").hit(en, 20, false)
	assert_bool(en.launch.active()).is_false()
	player.set_meta(&"ally_hero", true)
	_ctx(&"pado").hit(en, 20, false)
	assert_bool(en.launch.active()).is_false()
	player.remove_meta(&"ally_hero")
	_ctx(&"pado").hit(en, 20, false)
	assert_bool(en.launch.active()).is_true()


func test_tide_caps_live_slides() -> void:
	var tide := TIDE.effect as BranchRuleTide
	var n := 0
	for i in tide.max_live + 2:
		if tide.push(_ctx(&"haeil"), _enemy(SOLDIER, Vector2(120, 60 * i)), 20):
			n += 1
	assert_int(n).is_equal(tide.max_live)


func test_cut_bursts_on_need_with_stacked_damage() -> void:
	SynergyState.active.append(CUT)
	var cut := CUT.effect as BranchRuleCut
	var en := _enemy()
	var dealt := 0
	for i in cut.need - 1:
		var before := en.health.current
		_ctx(&"haeryong").hit(en, 10, false)
		dealt = before - en.health.current
		assert_int(dealt).is_equal(10)
		assert_int(cut.count(en)).is_equal(i + 1)
		now += cut.hit_gap + 0.01
	var b := en.health.current
	_ctx(&"counter").hit(en, 10, false)
	assert_int(b - en.health.current).is_equal(10 + roundi(10 * cut.need * cut.burst_frac))
	assert_int(cut.count(en)).is_equal(0)


func test_cut_gap_and_fade() -> void:
	var cut := CUT.effect as BranchRuleCut
	var en := _enemy()
	cut.add(null, en, 10)
	cut.add(null, en, 10)  # 같은 순간 두 번 = 하나
	assert_int(cut.count(en)).is_equal(1)
	now += cut.keep_time + 0.1
	assert_int(cut.count(en)).is_equal(0)


func test_cut_boss_needs_more_and_hits_softer() -> void:
	var cut := CUT.effect as BranchRuleCut
	var bd := SOLDIER.duplicate() as EnemyData
	bd.is_boss = true
	var boss := _enemy(bd)
	assert_int(cut.need_of(boss)).is_equal(cut.need + cut.boss_need_add)
	var extra := 0
	for i in cut.need_of(boss):
		extra = cut.add(null, boss, 10)
		now += cut.hit_gap + 0.01
	assert_int(extra).is_equal(roundi(10 * cut.need_of(boss) * cut.boss_frac))
	assert_int(cut.add(null, boss, 10)).is_equal(0)  # 터진 뒤 boss_gap 동안 안 쌓임
	assert_int(cut.count(boss)).is_equal(0)


func test_cut_need_drops_with_cards() -> void:
	var cut := CUT.effect as BranchRuleCut
	var en := _enemy()
	BranchRules.refresh(YI.upgrade_pool, {&"haeryong_wide": 3, &"haeryong_deep": 2})
	assert_int(BranchRules.level_of(cut)).is_equal(2)
	assert_int(cut.need_of(en)).is_equal(maxi(cut.need - 1, cut.need_min))


func test_cut_counts_basic_sword_hits() -> void:
	SynergyState.active.append(CUT)
	var cut := CUT.effect as BranchRuleCut
	var en := _enemy()
	assert_int(SynergyState.on_melee(player, en, 7)).is_equal(7)
	assert_int(cut.count(en)).is_equal(1)
	player.set_meta(&"ally_hero", true)
	now += 1.0
	SynergyState.on_melee(player, en, 7)
	assert_int(cut.count(en)).is_equal(1)
	player.remove_meta(&"ally_hero")


func test_lock_banner_names_the_rule() -> void:
	var wave: BranchDef = YI.upgrade_pool.branches[0]
	assert_str(BranchLockBanner.rule_of(wave)).contains(TIDE.title)
	rules.rules_on = false
	assert_str(BranchLockBanner.rule_of(wave)).is_empty()


func test_test_switch_lists_branch_rules() -> void:
	var found := false
	for it in TestToggles.items():
		if it.get("id") == &"branch_rules":
			found = it.get("prop") == "rules_on"
	assert_bool(found).is_true()


## 독립 검토 12-14: 민 기술은 날림 주사위를 쉰다 (한 명중에 날림 둘 X), 죽는 타는 밀지 않는다.
func test_tide_one_launch_per_hit_and_not_on_kill() -> void:
	SynergyState.active.append(TIDE)
	var en := _enemy()
	var c := _ctx(&"pado")
	c.hit(en, 20, true)
	var trackers := get_children().filter(func(n: Node) -> bool: return n is EnemyFling)
	assert_int(trackers.size()).is_equal(1)
	assert_bool(c.has_meta(EnemyFling.META_CAST)).is_true()
	var dying := _enemy(SOLDIER, Vector2(-120, 0))
	dying.health.current = 5
	_ctx(&"pado").hit(dying, 20, false)
	assert_bool(dying.has_meta(BranchRuleTide.KEY)).is_false()  # 물살이 안 밂 (죽은 몸 날림은 처치 날림 EnemyFling.kill 몫)


func test_switch_off_mid_run_stops_rule_hits() -> void:
	SynergyState.active.append(CUT)
	var cut := CUT.effect as BranchRuleCut
	var en := _enemy()
	rules.rules_on = false
	_ctx(&"haeryong").hit(en, 10, false)
	SynergyState.on_melee(player, en, 7)
	assert_int(cut.count(en)).is_equal(0)
