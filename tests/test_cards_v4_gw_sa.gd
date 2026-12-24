extends CardsV4Rig
## 패 v4 광개토·사임당: 넓게·많이는 장마다 늘고, 크기는 26 아래로 안 가고, 큰 나비는 늘 있다 (도우미 cards_v4_rig).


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


# --- 짝패

func test_pairs_need_only_cards_that_still_appear() -> void:
	for hero: HeroData in [GW, SA]:
		for s: SynergyDef in hero.upgrade_pool.synergies:
			for id in s.needs:
				assert_float(_card(hero, id).weight).override_failure_message("%s → %s" % [s.id, id]).is_greater(0.0)


# --- 큰 나비: 벌레 패 두 장부터 (메인 12-24)

func test_pile_starts_with_the_second_worm_card() -> void:
	for row: Array in [[{}, false], [{&"critter_more": 1}, false], [{&"critter_more": 2}, true], [{&"critter_more": 1, &"critter_long": 1}, true],
			[{&"critter_long": 2}, true], [{&"major_focus": 1}, true], [{&"major_butterflies": 1}, false], [{&"plum_wide": 3, &"ink_long": 3}, false]]:
		_build(SA, row[0])
		assert_bool(CritterPile.rule(player) != null).override_failure_message(str(row[0])).is_equal(row[1])


func test_big_butterfly_needs_no_branch_no_rule() -> void:
	var f := UpgradeFormsData.get_default()
	f.rules_on = false
	f.lock_on = false
	var rb := _build(SA, {&"critter_more": 2})
	assert_object(CritterPile.rule(player)).is_not_null()
	var boss := _foe(Vector2(120, 0), BOSS)
	var s := rb.hero.kit.tap as CritterSkill
	assert_int(s.max_alive).is_greater_equal(CritterPile.rule(player).pile_need)  # 두 장이면 문턱에 닿는다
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
	var rb := _build(SA, {&"critter_more": 2})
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
	_build(SA, {&"critter_more": 2})
	assert_object(CritterPile.rule(player)).is_not_null()
	player.set_meta(&"ally_hero", true)
	assert_object(CritterPile.rule(player)).is_null()
	assert_object(CritterPile.rule(_build(GW).player)).is_null()
