extends GdUnitTestSuite
## 패 v4 광개토·사임당 (메인 12-24): 패마다 '켜면 정말 달라짐'. 넓게·많이는 장마다 늘고, 변형은 실제로 쳐서 견준다.
## 큰 나비는 패·갈래와 상관없이 늘 있는 능력.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const MID := preload("res://data/enemies/waegun_commander.tres")
const BOSS := preload("res://data/enemies/boss_general.tres")
const EDGE := 340.0  ## 화면 끝 (넓게 3장 + 맨 위 단계)

var player: Player
var enemies: Array = []
var ctx: SkillContext
var _top := false
var _mode := -1
var _rules := []


func before_test() -> void:
	SynergyState.reset()
	enemies = []
	_top = SkillGrowthData.top_open
	_mode = SkillGrowthData.mode
	var f := UpgradeFormsData.get_default()
	_rules = [f.rules_on, f.lock_on]


func after_test() -> void:
	SkillGrowthData.top_open = _top
	SkillGrowthData.mode = _mode
	var f := UpgradeFormsData.get_default()
	f.rules_on = _rules[0]
	f.lock_on = _rules[1]
	SynergyState.reset()
	for c in get_children():
		if c is DamageZone or c is SummonCritter or c is WaveRake:
			c.free()


func _build(hero: HeroData, cards: Dictionary = {}) -> RunBuild:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.set_physics_process(false)
	var rb := RunBuild.new()
	rb.begin(player, null, null)
	for id: StringName in cards:
		for i in int(cards[id]):
			rb.apply(_card(rb.hero, id))
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e))
	return rb


func _card(h: HeroData, id: StringName) -> UpgradeDef:
	for u: UpgradeDef in h.upgrade_pool.upgrades + h.major_pool.upgrades:
		if u.id == id:
			return u
	fail("패 없음: %s" % id)
	return null


func _foe(at: Vector2, data: EnemyData = HEAVY) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 9999999
	e.health.current = 9999999
	e.set_meta(&"n", 0)
	e.set_meta(&"raw", 0)
	e.health.damaged.connect(func(_e: Node, _t: HealthActionType.Enum, a: int, _i: int, _m: float, _ap: int) -> void:
		e.set_meta(&"n", int(e.get_meta(&"n")) + 1)
		e.set_meta(&"raw", int(e.get_meta(&"raw")) + a))
	enemies.append(e)
	return e


## slot 기술을 한 번 내고 secs초 돌린다. 반환: 모든 적이 맞은 횟수.
func _use(rb: RunBuild, slot: StringName, secs: float, charge: float = 1.0) -> int:
	var d := rb.hero.kit.get(slot) as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, charge)
	for i in ceili(secs * 60.0):
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	return enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)


# --- 넓게·많이: 장마다 는다

func test_every_wide_and_many_card_grows_on_every_stack() -> void:
	var measure := {
		GW: {&"quake_wide": func(k: SkillKit) -> float: return (k.tap as QuakeSkill).reach(),
			&"quake_heavy": func(k: SkillKit) -> float: return (k.tap as QuakeSkill).beats,
			&"trail_wide": func(k: SkillKit) -> float: return (k.dash as ThunderTrailSkill).width,
			&"trail_power": func(k: SkillKit) -> float: return (k.dash as ThunderTrailSkill).beats,
			&"bolt_more": func(k: SkillKit) -> float: return (k.charge as LightningSkill).bolt_count(1.0),
			&"bolt_power": func(k: SkillKit) -> float: return (k.charge as LightningSkill).crackle_hits,
			&"conq_wide": func(k: SkillKit) -> float: return (k.counter as ConquerorSkill).radius,
			&"conq_power": func(k: SkillKit) -> float: return (k.counter as ConquerorSkill).beats},
		SA: {&"critter_more": func(k: SkillKit) -> float: return mini((k.tap as CritterSkill).count, (k.tap as CritterSkill).max_alive),
			&"critter_long": func(k: SkillKit) -> float: return (k.tap as CritterSkill).bites,
			&"ink_dmg": func(k: SkillKit) -> float: return (k.dash as InkBleedSkill).width,
			&"ink_long": func(k: SkillKit) -> float: return (k.dash as InkBleedSkill).duration,
			&"canvas_wide": func(k: SkillKit) -> float: return (k.charge as CanvasSkill).radius_for(1.0),
			&"canvas_dmg": func(k: SkillKit) -> float: return (k.charge as CanvasSkill).hits_for(1.0),
			&"plum_wide": func(k: SkillKit) -> float: return (k.counter as PlumBlossomSkill).radius,
			&"plum_dmg": func(k: SkillKit) -> float: return (k.counter as PlumBlossomSkill).beats},
	}
	for hero: HeroData in measure:
		for id: StringName in measure[hero]:
			var rb := _build(hero)
			var u := _card(rb.hero, id)
			assert_int(u.max_stacks).override_failure_message("%s 장 수" % id).is_equal(3)
			assert_float(u.weight).override_failure_message("%s 나옴" % id).is_greater(0.0)
			var was: float = measure[hero][id].call(rb.hero.kit)
			for i in 3:
				rb.apply(u)
				var now: float = measure[hero][id].call(rb.hero.kit)
				assert_float(now).override_failure_message("%s %d장: %s → %s" % [id, i + 1, was, now]).is_greater(was)
				was = now


## 기술마다 넓게 3 + 많이 3 + 큰 변형 둘 중 하나. 빠진 패는 id만 남고 나오지 않는다.
func test_each_skill_has_two_cards_and_two_majors() -> void:
	for hero: HeroData in [GW, SA]:
		var small := {}
		for u: UpgradeDef in hero.upgrade_pool.upgrades:
			if u.weight > 0.0 and u.mods[0].target in [&"tap", &"dash", &"charge", &"counter"]:
				small[u.mods[0].target] = int(small.get(u.mods[0].target, 0)) + 1
		var big := {}
		for u: UpgradeDef in hero.major_pool.upgrades:
			assert_str(String(u.form_of)).override_failure_message(String(u.id)).is_equal(String(u.mods[0].target))
			assert_int(u.vfx_level_gain).override_failure_message(String(u.id)).is_equal(1)
			big[u.form_of] = int(big.get(u.form_of, 0)) + 1
		for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
			assert_int(int(small.get(slot, 0))).override_failure_message("%s 작은 패" % slot).is_equal(2)
			assert_int(int(big.get(slot, 0))).override_failure_message("%s 큰 변형" % slot).is_equal(2)
	for id: StringName in [&"quake_daze", &"quake_finish"]:
		assert_float(_card(GW, id).weight).is_equal(0.0)
	for id: StringName in [&"critter_dmg", &"critter_quick", &"ink_heavy", &"canvas_hold", &"plum_heal", &"flower_bees"]:
		assert_float(_card(SA, id).weight).is_equal(0.0)


## 넓게 3장 + 맨 위 단계 = 화면 끝. 그 전엔 넘지 않아 넓게가 끝까지 보인다.
func test_wide_reaches_the_screen_edge_only_at_the_top() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	for row: Array in [[GW, &"quake_wide", &"tap", "radius"], [GW, &"conq_wide", &"counter", "radius"], [SA, &"canvas_wide", &"charge", "max_radius"], [SA, &"plum_wide", &"counter", "radius"]]:
		var bare := _build(row[0]).hero.kit.get(row[2]) as SkillDef
		bare.vfx_level = 99
		var full := _build(row[0], {row[1]: 3}).hero.kit.get(row[2]) as SkillDef
		full.vfx_level = 99
		var r0 := float(g.scaled_def(bare).get(row[3]))
		var r3 := float(g.scaled_def(full).get(row[3]))
		assert_float(r3).override_failure_message("%s 끝 %s" % [row[1], r3]).is_between(EDGE - 8.0, EDGE + 2.0)
		assert_float(r0).override_failure_message("%s 없이 %s" % [row[1], r0]).is_less(EDGE - 30.0)


## 패 0장은 26의 첫 물결(바탕 × 0.88)보다 작지 않다 (메인 12-24 밤). 26 값은 여기 적어 둔다.
func test_bare_reach_is_not_smaller_than_build_26() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	for row: Array in [[GW, &"tap", "radius", 180.0], [GW, &"dash", "width", 110.0], [GW, &"charge", "splash_radius", 80.0], [GW, &"counter", "radius", 250.0],
			[SA, &"dash", "width", 120.0], [SA, &"charge", "max_radius", 320.0], [SA, &"charge", "min_radius", 160.0], [SA, &"counter", "radius", 260.0]]:
		var line := []
		for lv: int in [0, 1, 3, 6, 7]:
			var d := _build(row[0]).hero.kit.get(row[1]) as SkillDef
			d.vfx_level = lv
			line.append(float(g.scaled_def(d).get(row[2])))
		print("[reach] %s %s.%s 26=%.0f v4=%s" % [row[0].id, row[1], row[2], float(row[3]) * 0.88, line])
		assert_float(line[0]).override_failure_message("%s %s" % [row[1], line]).is_greater_equal(float(row[3]) * 0.88 - 0.01)
		for i in 4:
			assert_float(line[i + 1]).is_greater(line[i])


## 속도 패는 한도까지: 공격 1.4배, 모으기 0.6배.
func test_speed_cards_stop_at_the_limit() -> void:
	var gw := _build(GW, {&"blade": 3, &"bolt_fast": 3}).hero
	assert_float(GW.attack.melee_interval / gw.attack.melee_interval).is_equal_approx(1.4, 0.02)
	assert_float(gw.kit.full_charge_time / GW.kit.full_charge_time).is_equal_approx(0.6, 0.01)
	var sa := _build(SA, {&"brush": 3}).hero
	assert_float(SA.attack.melee_interval / sa.attack.melee_interval).is_equal_approx(1.4, 0.02)


## 숨은 피해 %: 새로 나오는 패는 피해를 혼자 올리지 않는다 (횟수를 따라가는 짝 피해만).
func test_no_hidden_damage_cards() -> void:
	for hero: HeroData in [GW, SA]:
		for u: UpgradeDef in hero.upgrade_pool.upgrades + hero.major_pool.upgrades:
			if u.weight <= 0.0:
				continue
			for m in u.mods:
				assert_bool(m.property in [&"damage", &"damage_mult", &"daze_expose", &"last_bonus_damage"]).override_failure_message(String(u.id)).is_false()


# --- 큰 변형: 실제로 쳐서 견준다

func test_restamp_slams_the_same_spot_again() -> void:
	var rb := _build(GW)
	_foe(Vector2(90, 0))
	var once := await _use(rb, &"counter", 1.4)
	enemies.clear()
	rb = _build(GW, {&"major_restamp": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"counter", 1.4)).is_equal(once * 2)


func test_pillar_strikes_three_more_times() -> void:
	var rb := _build(GW)
	_foe(Vector2(90, 0))
	var bare := await _use(rb, &"charge", 3.2)
	enemies.clear()
	rb = _build(GW, {&"major_pillar": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"charge", 3.2)).is_equal(bare + 3)


func test_petals_bounce_to_neighbours_and_back_on_a_lone_foe() -> void:
	var rb := _build(SA)
	_foe(Vector2(90, 0))
	var bare := await _use(rb, &"counter", 1.2)
	enemies.clear()
	rb = _build(SA, {&"major_petal_hop": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"counter", 1.2)).is_equal(bare + 2)  # 혼자면 되돌아와 친다 (헛패 아님)
	enemies.clear()
	rb = _build(SA, {&"major_petal_hop": 1})
	_foe(Vector2(200, 0))
	var out := _foe(Vector2(340, 0))  # 매화 밖, 맞은 적 옆
	await _use(rb, &"counter", 1.2)
	assert_int(int(out.get_meta(&"n"))).is_equal(1)


func test_petals_are_capped_in_a_crowd() -> void:
	_build(SA)
	for i in 30:
		_foe(Vector2.from_angle(TAU * i / 30.0) * 120.0)
	ctx.skill = SA.kit.counter
	assert_int(PetalHop.throw(ctx, enemies, 2, 5)).is_equal(PetalHop.MAX_PETALS)


func test_long_hold_traps_one_second_more_at_any_charge() -> void:
	var a := _build(SA).hero.kit.charge as CanvasSkill
	var b := _build(SA, {&"major_long_hold": 1}).hero.kit.charge as CanvasSkill
	for c: float in [0.0, 0.5, 1.0]:
		assert_float(b.hold_for(c) - a.hold_for(c)).is_equal_approx(1.0, 0.001)


func test_folding_screen_squeezes_three_more_times() -> void:
	var a := _build(SA).hero.kit.charge as CanvasSkill
	var b := _build(SA, {&"major_screen": 1}).hero.kit.charge as CanvasSkill
	assert_int(b.hits_for(1.0) - a.hits_for(1.0)).is_equal(3)
	assert_float(float(b.damage) / b.hits_for(1.0)).is_equal_approx(float(a.damage) / a.hits_for(1.0), 0.8)  # 한 번의 세기는 그대로
	assert_float(b.damage_mult).is_equal(1.0)


func test_one_target_puts_every_critter_on_one_foe() -> void:
	for on: bool in [false, true]:
		enemies.clear()
		var rb := _build(SA, {&"major_focus": 1} if on else {})
		for i in 4:
			_foe(Vector2(70 + 40 * i, 60 * (i % 2)), SOLDIER)  # 졸병: 센 적은 이 패 없이도 모인다
		var s := rb.hero.kit.tap as CritterSkill
		ctx.skill = s
		var picked := {}
		var made: Array = []
		for i in 4:
			var c := s.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, s.bites)
			add_child(c)
			c.set_physics_process(false)
			c.global_position = Vector2(60 * i, 30)
			made.append(c)
			picked[c.pick_target()] = true
		assert_int(picked.size()).override_failure_message("한 놈 물기 %s" % on).is_equal(1 if on else 4)
		assert_int(s.bites).is_equal((SA.kit.tap as CritterSkill).bites + (2 if on else 0))
		for c: Node in made:
			c.free()


func test_one_target_moves_on_when_it_falls() -> void:
	_build(SA)
	var a := _foe(Vector2(50, 0))
	var b := _foe(Vector2(90, 0))
	assert_object(CritterPile.one_target(player, a)).is_same(a)
	assert_object(CritterPile.one_target(player, b)).is_same(a)
	a.health.current = 0
	assert_object(CritterPile.one_target(player, b)).is_same(b)


# --- 짝패

func test_pairs_need_only_cards_that_still_appear() -> void:
	for hero: HeroData in [GW, SA]:
		for s: SynergyDef in hero.upgrade_pool.synergies:
			for id in s.needs:
				assert_float(_card(hero, id).weight).override_failure_message("%s → %s" % [s.id, id]).is_greater(0.0)


# --- 큰 나비: 늘 있는 능력

func test_big_butterfly_needs_no_card_no_branch_no_rule() -> void:
	var f := UpgradeFormsData.get_default()
	f.rules_on = false
	f.lock_on = false
	var rb := _build(SA)
	assert_object(CritterPile.rule(player)).is_not_null()
	var boss := _foe(Vector2(120, 0), BOSS)
	var s := rb.hero.kit.tap as CritterSkill
	assert_int(s.max_alive).is_greater_equal(CritterPile.rule(player).pile_need)  # 패 없이 남는 벌레로 문턱에 닿는다
	for i in s.max_alive:
		var c := s.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, s.bites)
		c.add_to_group(CritterSkill.GROUP)
		add_child(c)
		c.set_physics_process(false)
		c.global_position = boss.global_position
		c.target = boss
	CritterPile._stack_at = -1000
	CritterPile.note_stack(player)  # 문턱을 넘으면 머리 위 나비
	assert_int(HeadMark.pick(HeadMark.of(boss)._until, EnemyAttack.now_sec())).is_equal(HeadMark.Kind.BUGS)
	ctx.skill = rb.hero.kit.counter
	var dmg := CritterPile.slam(ctx, 5)
	assert_int(dmg).is_greater(0)
	for i in 40:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_equal(1)


## 센 적은 같은 세기로 두 배 천천히 문다: 한 마리가 무는 횟수·모두 문 피해는 모으기가 없던 때 그대로.
func test_slow_bites_on_strong_foes_keep_the_total() -> void:
	var rb := _build(SA)
	var boss := _foe(Vector2(10, 0), MID)
	assert_int(CritterPile.rank(boss)).is_greater_equal(2)
	var s := rb.hero.kit.tap as CritterSkill
	ctx.skill = s
	var sums := []
	for pile: CritterPileData in [s.pile, null]:
		s.pile = pile
		boss.set_meta(&"n", 0)
		var c := s.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 30.0, s.bites)
		add_child(c)
		c.set_physics_process(false)
		c.global_position = boss.global_position
		boss.set_meta(&"raw", 0)  # 갑옷 곱하기 전 (작은 수는 갑옷에서 반올림된다)
		var ticks := 0
		while not c.is_queued_for_deletion() and ticks < 1200:
			c._physics_process(1.0 / 60.0)
			c.global_position = boss.global_position
			ticks += 1
		assert_int(int(boss.get_meta(&"n"))).is_equal(s.bites)
		sums.append([int(boss.get_meta(&"raw")), ticks])
	assert_int(sums[0][0]).is_equal(sums[1][0])
	assert_float(float(sums[0][1])).is_greater(sums[1][1] * 1.7)


func test_one_target_lets_go_when_far() -> void:
	_build(SA)
	var a := _foe(Vector2(50, 0))
	var b := _foe(Vector2(90, 0))
	CritterPile.one_target(player, a)
	a.global_position = Vector2(CritterPile.ONE_FAR + 50.0, 0)
	assert_object(CritterPile.one_target(player, b)).is_same(b)


## 영웅이 먼저 지워지고 벌레만 남아도 오류 없이 돈다.
func test_critter_outlives_its_hero() -> void:
	var rb := _build(SA)
	_foe(Vector2(50, 0))
	var p := Player.new()
	ctx.skill = rb.hero.kit.tap
	var c := (rb.hero.kit.tap as CritterSkill).make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, 4)
	c.owner_node = p
	add_child(c)
	p.free()
	assert_object(CritterPile.rule(c.owner_node)).is_null()
	assert_object(c.pick_target()).is_not_null()
	assert_float(c.bite_gap(enemies[0])).is_equal(c.hit_interval)


func test_ally_saimdang_has_no_pile() -> void:
	_build(SA)
	player.set_meta(&"ally_hero", true)
	assert_object(CritterPile.rule(player)).is_null()
	assert_object(CritterPile.rule(_build(GW).player)).is_null()
