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


func test_crack_one_line_per_cast_staggers_trash_once() -> void:
	var crack := CRACK.effect as BranchRuleCrack
	BranchRules.refresh(GW.upgrade_pool, {&"quake_daze": 1, &"quake_heavy": 1, &"conq_power": 1})  # 링 꼬임 없이: 넓은 진동·기회 X
	assert_bool(SynergyState.is_active(&"gw_rule_crack")).is_true()
	var a := _enemy(Vector2(0, -90))
	var b := _enemy(Vector2(10, -100))
	var ctx := _ctx(&"quake")
	crack.on_hit(ctx, a, 10)
	crack.on_hit(ctx, b, 10)  # 같은 순간 두 적 = 줄 하나
	now += 0.2
	crack.on_hit(ctx, a, 10)  # 둘째 박자 (같은 시전) = 그대로 하나
	assert_int(BranchRuleCrack.live.size()).is_equal(1)
	now -= 0.2
	var walker := _enemy(Vector2(0, -60))  # 줄 위 (광개토 위쪽)
	var off := _enemy(Vector2(200, 0))
	BranchRuleCrack.tick(_enemies())
	assert_bool(walker.is_stunned()).is_true()
	assert_bool(off.is_stunned()).is_false()
	walker._stun_left = 0.0
	BranchRuleCrack.tick(_enemies())
	assert_bool(walker.is_stunned()).is_false()  # 적마다 한 번


func test_crack_never_staggers_commanders() -> void:
	var crack := CRACK.effect as BranchRuleCrack
	BranchRules.refresh(GW.upgrade_pool, _earth())
	var elite := SOLDIER.duplicate() as EnemyData
	elite.is_elite = true
	crack.on_hit(_ctx(&"quake"), _enemy(Vector2(0, -90)), 10)
	var e := _enemy(Vector2(0, -70), elite)
	BranchRuleCrack.tick(_enemies())
	assert_bool(e.is_stunned()).is_false()


func test_crack_twists_length_life_ring_resurge() -> void:
	var crack := CRACK.effect as BranchRuleCrack
	BranchRules.refresh(GW.upgrade_pool, _earth({&"conq_power": 1, &"quake_heavy": 1}))
	assert_float(float(crack.v(&"length"))).is_equal_approx(crack.length + 60.0, 0.01)
	assert_float(float(crack.v(&"life"))).is_equal_approx(crack.life + 2.0, 0.01)
	crack.on_hit(_ctx(&"conqueror"), _enemy(Vector2(0, -90)), 10)
	assert_float(float(BranchRuleCrack.live[0]["ring"])).is_greater(0.0)
	var ringer := _enemy(Vector2(90, 0))  # 둘레 고리 위
	BranchRuleCrack.tick(_enemies())
	assert_bool(ringer.is_stunned()).is_true()
	ringer._stun_left = 0.0
	now += float(crack.v(&"life")) + 0.01
	BranchRuleCrack.tick(_enemies())  # 끝 → 다시 솟아 한 번 더
	assert_bool(ringer.is_stunned()).is_true()
	assert_int(BranchRuleCrack.live.size()).is_equal(1)
	now += crack.resurge_time + 0.01
	BranchRuleCrack.tick(_enemies())
	assert_int(BranchRuleCrack.live.size()).is_equal(0)


func test_bolt_jumps_to_nearest_after_gap() -> void:
	var bolt := BOLT.effect as BranchRuleBolt
	BranchRules.refresh(GW.upgrade_pool, {&"trail_power": 1, &"trail_wide": 1, &"bolt_power": 1})
	var hit := _enemy(Vector2(0, -100))
	var near := _enemy(Vector2(60, -100))
	var far := _enemy(Vector2(500, -100))
	bolt.on_hit(_ctx(&"lightning"), hit, 40)
	var before := near.health.current
	BranchRuleBolt.tick()
	assert_int(near.health.current).is_equal(before)  # gap 전
	now += bolt.gap + 0.01
	BranchRuleBolt.tick()
	assert_int(before - near.health.current).is_equal(roundi(40 * bolt.frac))
	assert_bool(near.is_stunned()).is_true()  # 지직임 꼬임: 묶임
	assert_int(far.health.current).is_equal(99999)
	assert_int(BranchRuleBolt.strokes.size()).is_equal(1)


func test_bolt_twists_jumps_forks_and_boss_damage_only() -> void:
	var bolt := BOLT.effect as BranchRuleBolt
	BranchRules.refresh(GW.upgrade_pool, _thunder({&"trail_power": 1, &"bolt_power": 1}))
	assert_int(int(bolt.v(&"jumps"))).is_equal(2)
	assert_int(int(bolt.v(&"forks"))).is_equal(2)
	var boss_d := SOLDIER.duplicate() as EnemyData
	boss_d.is_boss = true
	var hit := _enemy(Vector2(0, -100))
	var a := _enemy(Vector2(50, -100))
	var b := _enemy(Vector2(-50, -100), boss_d)
	bolt.on_hit(_ctx(&"thunder_trail"), hit, 40)
	assert_int(BranchRuleBolt.pending.size()).is_equal(2)  # 두 갈래
	now += 0.2
	BranchRuleBolt.tick()
	assert_int(a.health.current).is_less(99999)
	assert_int(b.health.current).is_less(99999)
	assert_bool(b.is_stunned()).is_false()  # 대장은 피해만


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


func test_card_line_names_rule() -> void:
	var pool := GW.upgrade_pool
	var u := pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.id == &"quake_daze")[0] as UpgradeDef
	BranchRules.refresh(pool, {&"quake_daze": 1})
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_equal("잠기면 땅 갈라짐 · 휘청 0.4 → 0.7초")


func test_drop_lines_once_per_enemy_and_keep_main_line() -> void:
	var crack := CRACK.effect as BranchRuleCrack
	BranchRules.refresh(GW.upgrade_pool, _earth({&"quake_finish": 1}))
	var ctx := _ctx(&"quake")
	var foes: Array[Enemy] = []
	for i in 8:
		foes.append(_enemy(Vector2(-140 + 40 * i, -100)))
	for en in foes:
		crack.on_hit(ctx, en, 10)
	crack.on_hit(ctx, foes[0], 10)  # 같은 적 다시 = 짧은 줄 더 없음
	assert_int(BranchRuleCrack.live.size()).is_equal(crack.max_live)
	assert_int(BranchRuleCrack.live.filter(func(c: Dictionary) -> bool: return not c["drop"]).size()).is_equal(1)
