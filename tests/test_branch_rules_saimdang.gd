extends GdUnitTestSuite
## 사임당 갈래 규칙 (사용자 12-14 승인): 벌레 = 알 낳기 (쓰러뜨린 졸병 자리 알 → 작은 풀벌레, 최대 마리), 먹 = 먹 옮겨 번짐
## (먹에 쓰러진 졸병 자리 웅덩이, 든 적 느림). 잠긴 갈래만 켜짐, 패마다 꼬임 한 줄 (범위·수·시간만).

const SD := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EGG := preload("res://data/upgrades/branch_rules/shin_saimdang_egg.tres")
const POOL := preload("res://data/upgrades/branch_rules/shin_saimdang_pool.tres")

var rules: UpgradeFormsData
var keep := {}
var player: Player
var now := 100.0
var _pool: UpgradePool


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
	for n in get_tree().get_nodes_in_group(BranchRuleEgg.GROUP):
		n.free()
	for k in keep:
		rules.set(k, keep[k])
	SynergyState.reset()
	EnemyAttack.clock = Callable()


func _enemy(pos: Vector2, hp: int = 99999, data: EnemyData = SOLDIER) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = maxi(hp, 1)
	e.health.current = hp
	return e


func _critter_skill() -> SkillDef:
	for s in [SD.kit.tap, SD.kit.dash, SD.kit.charge, SD.kit.counter]:
		if s is CritterSkill:
			return s
	return null


func _ctx(skill: SkillDef) -> SkillContext:
	var c := SkillContext.new()
	c.player = player
	c.world = self
	c.hit_stop_enabled = false
	c.skill = skill
	return c


func _named(id: StringName) -> SkillDef:
	var s := SkillDef.new()
	s.id = id
	return s


func _enemies() -> Array:
	return get_tree().get_nodes_in_group(Enemy.GROUP)


## 갈래는 30 두 줄 셈에서 자료로 꺼 둠: 규칙 자체는 갈래를 켠 묶음으로 본다.
func _lit() -> UpgradePool:
	if _pool == null:
		_pool = SD.upgrade_pool.duplicate() as UpgradePool
		var list: Array[BranchDef] = []
		for row: Array in [[&"ink", POOL], [&"critter", EGG]]:
			var br := BranchDef.new()
			br.id = row[0]
			br.rule = row[1]
			list.append(br)
		_pool.branches = list
		var cards: Array[UpgradeDef] = []
		for u: UpgradeDef in _pool.upgrades:  # canvas_fast = 네 영웅이 같이 쓰는 기본 패 (기 모으기 빨리), 갈래가 없다
			u = u.duplicate() as UpgradeDef
			var kind := String(u.id).split("_")[0]
			u.branch = &"ink" if kind in ["ink", "canvas"] and u.id != &"canvas_fast" else (&"critter" if kind in ["critter", "plum", "flower"] and u.id != &"plum_wide" else &"")
			cards.append(u)
		_pool.upgrades = cards
	return _pool


func test_both_branches_carry_rules_and_every_card_a_line() -> void:
	for br in _lit().branches:
		var rule := br.rule.effect as BranchRule
		assert_object(rule).is_not_null()
		for u in _lit().upgrades:
			if u.branch == br.id and u != br.reward and u.id != &"flower_bees":  # 꽃벌은 없앤 간판 (id만)
				assert_object(rule.twist_of(u.id)).override_failure_message("%s has no twist" % u.id).is_not_null()
	assert_object(_critter_skill()).is_not_null()


func test_kill_lays_egg_that_hatches_capped() -> void:
	var egg := EGG.effect as BranchRuleEgg
	BranchRules.refresh(_lit(), {&"critter_more": 1, &"critter_dmg": 1, &"critter_long": 1})
	assert_bool(SynergyState.is_active(&"sd_rule_egg")).is_true()
	var ctx := _ctx(_critter_skill())
	egg.on_hit(ctx, _enemy(Vector2(0, -100), 50), 10)  # 살아 있음 = 알 없음
	assert_int(BranchRuleEgg.eggs.size()).is_equal(0)
	for i in 3:
		egg.on_hit(ctx, _enemy(Vector2(40 * i, -100), 0), 10)  # 쓰러짐
	assert_int(BranchRuleEgg.eggs.size()).is_equal(3)
	BranchRuleEgg.tick(get_tree())
	assert_int(get_tree().get_nodes_in_group(BranchRuleEgg.GROUP).size()).is_equal(0)  # 아직
	now += float(egg.v(&"hatch_time")) + 0.01
	BranchRuleEgg.tick(get_tree())
	var hatched := get_tree().get_nodes_in_group(BranchRuleEgg.GROUP)
	assert_int(hatched.size()).is_equal(int(egg.v(&"max_alive")))  # 알 3 × 2마리 → 최대 3
	var c := hatched[0] as SummonCritter
	assert_float(c.lifetime).is_equal_approx(egg.life + 1.5, 0.01)
	assert_int(c.bites).is_equal(egg.bites + 1)
	assert_bool(c.is_in_group(CritterSkill.GROUP)).is_false()  # 풀벌레 최대 수 정리에 안 셈


func test_egg_not_from_commanders_or_other_skills() -> void:
	var egg := EGG.effect as BranchRuleEgg
	BranchRules.refresh(_lit(), {&"critter_more": 1, &"critter_dmg": 1, &"critter_long": 1})
	var elite := SOLDIER.duplicate() as EnemyData
	elite.is_elite = true
	egg.on_hit(_ctx(_critter_skill()), _enemy(Vector2(0, -100), 0, elite), 10)
	egg.on_hit(_ctx(_named(&"ink_bleed")), _enemy(Vector2(40, -100), 0), 10)
	assert_int(BranchRuleEgg.eggs.size()).is_equal(0)


func test_plum_twist_lays_every_third_and_cap_five() -> void:
	var egg := EGG.effect as BranchRuleEgg
	BranchRules.refresh(_lit(), {&"plum_heal": 1, &"plum_dmg": 1, &"critter_quick": 1})
	assert_int(int(egg.v(&"max_alive"))).is_equal(5)
	var ctx := _ctx(_named(&"plum"))
	player.hero = SD
	for i in 6:
		egg.on_hit(ctx, _enemy(Vector2(40 * i, -100), 50), 10)
	assert_int(BranchRuleEgg.eggs.size()).is_equal(2)
	rules.rules_on = false
	BranchRuleEgg.tick(get_tree())
	assert_int(BranchRuleEgg.eggs.size()).is_equal(0)


func test_ink_kill_pool_slows_and_roots_once() -> void:
	var pool := POOL.effect as BranchRulePool
	BranchRules.refresh(_lit(), {&"ink_heavy": 1, &"ink_dmg": 1, &"ink_long": 1})
	assert_bool(SynergyState.is_active(&"sd_rule_pool")).is_true()
	pool.on_hit(_ctx(_named(&"ink_bleed")), _enemy(Vector2(0, -100), 0), 10)
	assert_int(BranchRulePool.pools.size()).is_equal(1)
	var walker := _enemy(Vector2(60, -100))  # 반경 75 안
	var off := _enemy(Vector2(300, -100))
	BranchRulePool.tick(_enemies())
	assert_bool(walker.is_stunned()).is_true()
	assert_float(walker.speed_scale()).is_less(1.0)
	assert_float(off.speed_scale()).is_equal(1.0)
	walker._stun_left = 0.0
	BranchRulePool.tick(_enemies())
	assert_bool(walker.is_stunned()).is_false()  # 묶임은 처음 한 번
	now += float(pool.v(&"life")) + 0.01
	BranchRulePool.tick(_enemies())
	assert_int(BranchRulePool.pools.size()).is_equal(1)  # 옮겨 번짐 한 번 (12-24 기본): 가까운 졸병 자리로
	now += float(pool.v(&"life")) + 0.01
	BranchRulePool.tick(_enemies())
	assert_int(BranchRulePool.pools.size()).is_equal(0)  # 둘째는 더 안 옮김


func test_two_pools_link_into_a_strip() -> void:  # 웅덩이 잇기 (12-24): 둘 사이 띠 위 적도 느려짐
	var pool := POOL.effect as BranchRulePool
	BranchRules.refresh(_lit(), {&"ink_heavy": 1, &"ink_dmg": 1, &"ink_long": 1})
	pool.on_hit(_ctx(_named(&"ink_bleed")), _enemy(Vector2(0, -100), 0), 10)
	pool.on_hit(_ctx(_named(&"ink_bleed")), _enemy(Vector2(200, -100), 0), 10)
	var mid := _enemy(Vector2(100, -100))  # 반경 50 밖 (둘 가운데), 띠 안
	var far := _enemy(Vector2(100, -300))
	BranchRulePool.tick(_enemies())
	assert_float(mid.speed_scale()).is_less(1.0)
	assert_float(far.speed_scale()).is_equal(1.0)


func test_canvas_lay_cap_and_hop() -> void:
	var pool := POOL.effect as BranchRulePool
	BranchRules.refresh(_lit(), {&"canvas_wide": 1, &"canvas_hold": 1, &"canvas_dmg": 1})
	assert_int(int(pool.v(&"max_pools"))).is_equal(6)
	for i in 8:
		pool.on_hit(_ctx(_named(&"canvas")), _enemy(Vector2(100 * i, -400), 500), 10)  # 갇힌 졸병 (살아 있음)
	assert_int(BranchRulePool.pools.size()).is_equal(6)
	BranchRulePool.clear_live()
	pool.on_hit(_ctx(_named(&"ink_bleed")), _enemy(Vector2(0, 200), 0), 10)
	var nxt := _enemy(Vector2(120, 200))
	now += float(pool.v(&"life")) + 0.01
	BranchRulePool.tick(_enemies())
	assert_int(BranchRulePool.pools.size()).is_equal(1)  # 옮겨 번짐
	assert_vector(BranchRulePool.pools[0]["pos"]).is_equal(nxt.global_position)


func test_card_line_names_rule() -> void:
	var pool := _lit()
	var u := pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.id == &"plum_dmg")[0] as UpgradeDef
	BranchRules.refresh(pool, {&"plum_dmg": 1})
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_equal("잠기면 알 낳기 · 깬 벌레 최대 3 → 5")
