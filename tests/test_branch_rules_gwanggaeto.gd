extends GdUnitTestSuite
## 광개토 갈래 규칙 (사용자 12-14 승인): 땅 = 땅 갈라짐 (줄에 닿은 졸병 휘청, 지휘관 X), 벼락 = 번개 튐 (가까운 적으로 튐).
## 잠긴 갈래만 켜짐, 패마다 꼬임 한 줄 (범위·수·시간만).

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const CRACK := preload("res://data/upgrades/branch_rules/gwanggaeto_crack.tres")
const BOLT := preload("res://data/upgrades/branch_rules/gwanggaeto_bolt.tres")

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


func _earth(extra: Dictionary = {}) -> Dictionary:
	var s := {&"quake_wide": 1, &"quake_daze": 1, &"conq_window": 1}
	s.merge(extra, true)
	return s


func _thunder(extra: Dictionary = {}) -> Dictionary:
	var s := {&"trail_wide": 1, &"bolt_fast": 1, &"bolt_more": 1}
	s.merge(extra, true)
	return s


func _enemies() -> Array:
	return get_tree().get_nodes_in_group(Enemy.GROUP)


func test_both_branches_carry_rules_and_every_card_a_line() -> void:
	for br in GW.upgrade_pool.branches:
		var rule := br.rule.effect as BranchRule
		assert_object(rule).is_not_null()
		for u in GW.upgrade_pool.upgrades:
			if u.branch == br.id and u != br.reward:
				assert_object(rule.twist_of(u.id)).override_failure_message("%s has no twist" % u.id).is_not_null()
	assert_array((CRACK.effect as BranchRule).skills).contains_exactly_in_any_order([&"quake", &"conqueror"])
	assert_array((BOLT.effect as BranchRule).skills).contains_exactly_in_any_order([&"thunder_trail", &"lightning"])


func test_crack_never_staggers_commanders() -> void:
	var crack := CRACK.effect as BranchRuleCrack
	BranchRules.refresh(GW.upgrade_pool, _earth())
	var elite := SOLDIER.duplicate() as EnemyData
	elite.is_elite = true
	crack.on_hit(_ctx(&"quake"), _enemy(Vector2(0, -90)), 10)
	var e := _enemy(Vector2(0, -70), elite)
	BranchRuleCrack.tick(_enemies())
	assert_bool(e.is_stunned()).is_false()


func test_bolt_not_from_other_skills_and_switch_off() -> void:
	var bolt := BOLT.effect as BranchRuleBolt
	BranchRules.refresh(GW.upgrade_pool, _thunder())
	_enemy(Vector2(50, -100))
	bolt.on_hit(_ctx(&"quake"), _enemy(Vector2(0, -100)), 40)
	assert_int(BranchRuleBolt.pending.size()).is_equal(0)
	bolt.on_hit(_ctx(&"lightning"), _enemy(Vector2(0, -120)), 40)
	assert_int(BranchRuleBolt.pending.size()).is_greater(0)
	rules.rules_on = false
	BranchRuleBolt.tick()
	assert_int(BranchRuleBolt.pending.size()).is_equal(0)
