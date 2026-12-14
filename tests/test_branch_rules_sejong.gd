extends GdUnitTestSuite
## 세종 갈래 규칙 (사용자 12-14 승인): 글자 = 되울림 (맞은 자리에서 소리가 한 번 더, 졸병 밀림), 별 = 별 잇기 (별 사이 선에 닿은 적 맞음).
## 잠긴 갈래만 켜짐, 패마다 꼬임 한 줄 (범위·수·시간만).

const SJ := preload("res://data/heroes/sejong.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const ECHO := preload("res://data/upgrades/branch_rules/sejong_echo.tres")
const STARS := preload("res://data/upgrades/branch_rules/sejong_stars.tres")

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


func _enemy(pos: Vector2, data: EnemyData = SOLDIER) -> Enemy:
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


func _enemies() -> Array:
	return get_tree().get_nodes_in_group(Enemy.GROUP)


func test_both_branches_carry_rules_and_every_card_a_line() -> void:
	for br in SJ.upgrade_pool.branches:
		var rule := br.rule.effect as BranchRule
		assert_object(rule).is_not_null()
		for u in SJ.upgrade_pool.upgrades:
			if u.branch == br.id and u != br.reward:
				assert_object(rule.twist_of(u.id)).override_failure_message("%s has no twist" % u.id).is_not_null()
	assert_array((ECHO.effect as BranchRule).skills).contains_exactly_in_any_order([&"jeongeum", &"sundial"])
	assert_array((STARS.effect as BranchRule).skills).contains_exactly_in_any_order([&"meteor", &"constellation"])


func test_echo_rings_after_delay_pushes_trash_not_commanders() -> void:
	var echo := ECHO.effect as BranchRuleEcho
	BranchRules.refresh(SJ.upgrade_pool, {&"jeong_dmg": 1, &"jeong_wide": 1, &"sundial_dmg": 1})
	assert_bool(SynergyState.is_active(&"sj_rule_echo")).is_true()
	var hit := _enemy(Vector2(0, -150))
	var elite_d := SOLDIER.duplicate() as EnemyData
	elite_d.is_elite = true
	var elite := _enemy(Vector2(20, -150), elite_d)
	var far := _enemy(Vector2(400, -150))
	echo.on_hit(_ctx(&"jeongeum"), hit, 50)
	echo.on_hit(_ctx(&"jeongeum"), hit, 50)  # 같은 적 간격 안 = 한 번만
	assert_int(BranchRuleEcho.pending.size()).is_equal(1)
	BranchRuleEcho.tick(_enemies())
	assert_int(hit.health.current).is_equal(99999)  # 아직
	now += float(echo.v(&"delay")) + 0.01
	BranchRuleEcho.tick(_enemies())
	assert_int(99999 - hit.health.current).is_equal(roundi(50 * echo.frac))
	assert_bool(hit.launch.active()).is_true()  # 졸병 밀림
	assert_bool(hit.is_stunned()).is_true()  # 꼬임 멈춤
	assert_int(elite.health.current).is_less(99999)  # 지휘관 피해만
	assert_bool(elite.launch.active()).is_false()  # 지휘관은 안 밀림 (맞은 경직은 보통 피격)
	assert_int(far.health.current).is_equal(99999)
	assert_int(BranchRuleEcho.pending.size()).is_equal(1)  # 꼬임 +1번 = 한 번 더
	now += float(echo.v(&"delay")) + 0.01
	BranchRuleEcho.tick(_enemies())
	assert_int(BranchRuleEcho.pending.size()).is_equal(0)


func test_echo_not_from_star_skills_and_switch_off() -> void:
	var echo := ECHO.effect as BranchRuleEcho
	BranchRules.refresh(SJ.upgrade_pool, {&"jeong_dmg": 1, &"jeong_wide": 1, &"jeong_long": 1})
	echo.on_hit(_ctx(&"meteor"), _enemy(Vector2(0, -150)), 50)
	assert_int(BranchRuleEcho.pending.size()).is_equal(0)
	echo.on_hit(_ctx(&"sundial"), _enemy(Vector2(60, -150)), 50)
	assert_int(BranchRuleEcho.pending.size()).is_equal(1)
	rules.rules_on = false
	BranchRuleEcho.tick(_enemies())
	assert_int(BranchRuleEcho.pending.size()).is_equal(0)


func test_stars_one_per_cast_line_hits_crossing_enemy() -> void:
	var stars := STARS.effect as BranchRuleStars
	BranchRules.refresh(SJ.upgrade_pool, {&"meteor_dmg": 1, &"meteor_wide": 1, &"star_dmg": 1})
	assert_bool(SynergyState.is_active(&"sj_rule_stars")).is_true()
	var c1 := _ctx(&"meteor")
	stars.on_hit(c1, _enemy(Vector2(-100, -200)), 30)
	stars.on_hit(c1, _enemy(Vector2(-90, -210)), 30)  # 같은 시전 = 별 하나
	assert_int(BranchRuleStars.stars.size()).is_equal(1)
	stars.on_hit(_ctx(&"constellation"), _enemy(Vector2(100, -200)), 30)
	assert_int(BranchRuleStars.stars.size()).is_equal(2)
	assert_int(BranchRuleStars.segments().size()).is_equal(1)
	var cross := _enemy(Vector2(0, -200))
	var off := _enemy(Vector2(0, -320))
	BranchRuleStars.tick(_enemies())
	assert_int(99999 - cross.health.current).is_equal(stars.line_damage)
	assert_int(off.health.current).is_equal(99999)
	now += 0.3
	BranchRuleStars.tick(_enemies())
	assert_int(99999 - cross.health.current).is_equal(stars.line_damage)  # 간격 안 = 한 번
	now += float(stars.v(&"tick_gap"))
	BranchRuleStars.tick(_enemies())
	assert_int(99999 - cross.health.current).is_equal(stars.line_damage * 2)


func test_stars_cap_life_and_link_self() -> void:
	var stars := STARS.effect as BranchRuleStars
	BranchRules.refresh(SJ.upgrade_pool, {&"star_more": 1, &"star_fast": 1, &"star_dmg": 1})
	assert_int(int(stars.v(&"max_stars"))).is_equal(5)
	for i in 7:
		stars.on_hit(_ctx(&"meteor"), _enemy(Vector2(-150 + 50 * i, -200)), 30)
	assert_int(BranchRuleStars.stars.size()).is_equal(5)
	assert_int(BranchRuleStars.segments().size()).is_equal(5)  # 별 4선 + 세종까지 1
	now += float(stars.v(&"life")) + 0.01
	BranchRuleStars.tick(_enemies())
	assert_int(BranchRuleStars.stars.size()).is_equal(0)
	stars.on_hit(_ctx(&"meteor"), _enemy(Vector2(0, -200)), 30)
	rules.rules_on = false
	BranchRuleStars.tick(_enemies())
	assert_int(BranchRuleStars.stars.size()).is_equal(0)


func test_card_line_names_rule() -> void:
	var pool := SJ.upgrade_pool
	var u := pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.id == &"star_more")[0] as UpgradeDef
	BranchRules.refresh(pool, {&"star_more": 1})
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_equal("잠기면 별 잇기 · 남는 별 3 → 5")
