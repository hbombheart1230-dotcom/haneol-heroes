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
			&"bolt_wide": func(k: SkillKit) -> float: return (k.charge as LightningSkill).splash_radius,
			&"conq_wide": func(k: SkillKit) -> float: return (k.counter as ConquerorSkill).radius,
			&"conq_power": func(k: SkillKit) -> float: return (k.counter as ConquerorSkill).beats},
		SA: {&"critter_more": func(k: SkillKit) -> float: return mini((k.tap as CritterSkill).count, (k.tap as CritterSkill).max_alive),
			&"critter_long": func(k: SkillKit) -> float: return (k.tap as CritterSkill).bites,
			&"ink_dmg": func(k: SkillKit) -> float: return (k.dash as InkBleedSkill).width,
			&"ink_long": func(k: SkillKit) -> float: return (k.dash as InkBleedSkill).rebloom,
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


## 기술마다 넓게 하나 + 많이 하나 + 저절로 붙는 완성 하나 (30). 빠진 패는 id만 남고 나오지 않는다.
func test_each_skill_has_two_cards_and_two_majors() -> void:
	for hero: HeroData in [SA]:  # 광개토는 두 줄 셈 (30, test_skill_rows_heroes)
		var small := {}
		for u: UpgradeDef in hero.upgrade_pool.upgrades:
			if u.weight > 0.0 and u.mods[0].target in [&"tap", &"dash", &"charge", &"counter"]:
				small[u.mods[0].target] = int(small.get(u.mods[0].target, 0)) + 1
		var big := {}
		for u: UpgradeDef in hero.major_pool.upgrades:
			assert_float(u.weight).is_equal(0.0)
			if not u.auto:
				continue
			assert_str(String(u.form_of)).override_failure_message(String(u.id)).is_equal(String(u.mods[0].target))
			assert_int(u.vfx_level_gain).override_failure_message(String(u.id)).is_equal(1)
			big[u.form_of] = int(big.get(u.form_of, 0)) + 1
		for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
			assert_int(int(small.get(slot, 0))).override_failure_message("%s 작은 패" % slot).is_equal(2)
			assert_int(int(big.get(slot, 0))).override_failure_message("%s 완성" % slot).is_equal(1)
	for id: StringName in [&"quake_daze", &"quake_finish"]:
		assert_float(_card(GW, id).weight).is_equal(0.0)
	for id: StringName in [&"critter_dmg", &"critter_quick", &"ink_heavy", &"canvas_hold", &"plum_heal", &"flower_bees"]:
		assert_float(_card(SA, id).weight).is_equal(0.0)


## 넓게 4장 = 화면 끝. 그 전엔 넘지 않아 넓게가 끝까지 보인다.
func test_wide_reaches_the_screen_edge_only_at_the_top() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	for row: Array in [[SA, &"canvas_wide", &"charge", "max_radius"], [SA, &"plum_wide", &"counter", "radius"]]:
		var bare := _build(row[0]).hero.kit.get(row[2]) as SkillDef
		var full := _build(row[0], {row[1]: 4}).hero.kit.get(row[2]) as SkillDef
		var r0 := float(g.scaled_def(bare).get(row[3]))
		var r3 := float(g.scaled_def(full).get(row[3]))
		assert_float(r3).override_failure_message("%s 끝 %s" % [row[1], r3]).is_between(EDGE - 8.0, EDGE + 2.0)
		assert_float(r0).override_failure_message("%s 없이 %s" % [row[1], r0]).is_less(EDGE - 30.0)


## 넓게는 눈에 보여야 한다 (메인 12-24): 4장이면 맞는 지름도 그림 지름도 25% 넘게 커진다.
## 화폭만 19%: 패 0장(26 첫 물결 282px)과 화면 끝(340px) 사이가 그만큼뿐이다 (덜 모은 화폭은 60% 넘게 커진다).
func test_three_wide_cards_grow_hit_and_picture() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	GwStormMesh._made.clear(); GwStormMesh._half.clear(); GwStormMesh._trunks.clear()  # 0장 벼락의 가지 끝은 그물을 지을 때의 난수: 늘 같은 것으로
	VfxRng.seed_for_test(3)
	GwStormMesh.of(&"run")
	VfxRng.reset()
	for row: Array in [[GW, &"quake_wide", &"tap", "radius", 20.0, 1.25], [GW, &"trail_wide", &"dash", "width", 0.0, 1.25], [GW, &"conq_wide", &"counter", "radius", 20.0, 1.25],
			[SA, &"ink_dmg", &"dash", "width", 0.0, 1.25], [SA, &"canvas_wide", &"charge", "max_radius", 0.0, 1.19], [SA, &"canvas_wide", &"charge", "min_radius", 0.0, 1.6],
			[SA, &"plum_wide", &"counter", "radius", 20.0, 1.25]]:
		var hit := []
		var pic := []
		for k: int in [0, 1, 4]:
			var d := _build(row[0], {row[1]: k} if k > 0 else {}).hero.kit.get(row[2]) as SkillDef
			d = g.scaled_def(d)
			var r := float(d.get(row[3]))
			hit.append(roundi(r * (1.0 if row[3] == "width" else 2.0)))
			pic.append(roundi(_picture(d, r, float(row[4]))))
		print("[wide] %s %s 맞는 지름 0·1·4장 %s (×%.2f), 그림 %s (×%.2f)" % [row[1], row[3], hit, float(hit[2]) / hit[0], pic, float(pic[2]) / pic[0]])
		assert_float(float(hit[2]) / hit[0]).override_failure_message("%s 맞는 자리 %s" % [row[1], hit]).is_greater_equal(row[5])
		assert_float(float(pic[2]) / pic[0]).override_failure_message("%s 그림 %s" % [row[1], pic]).is_greater_equal(minf(row[5], 1.19) if row[1] == &"canvas_wide" else 1.24)


## 이 기술의 가장 넓은 그림 지름 (폰 화면 세계 너비 660px, 화면 상한까지 셈).
func _picture(d: SkillDef, r: float, edge: float) -> float:
	if d is QuakeSkill:  # 갈라짐이 가장 멀리 간 끝
		var far := 0.0
		for p: Dictionary in QuakeEarthFx.plan((d as QuakeSkill).earth, 2, r + edge, 7, d.wide_k()):
			for q: Vector2 in p["pts"]:
				far = maxf(far, q.length())
		return far * 2.0
	if d is ThunderTrailSkill:  # 벼락 한 획의 폭: 가지 끝 + 줄기 굵기 (길 300px)
		return GwStorm.run_reach(0, 300.0, r) * 2.0
	if d is InkBleedSkill:  # 웅덩이 끝 지름
		return r * (d as InkBleedSkill).grow_to * 2.0
	if d is CanvasSkill:  # 두르는 먹 테 = 맞는 끝
		return r * 2.0
	FxCoverage.cap_k = d.wide_k()
	var size := float(FxCoverage.plan(d.vfx_impact, d.vfx_level, r + edge, SkillStageFeel.new(), 660.0)["size"])
	FxCoverage.cap_k = 1.0
	return size


## 패 0장은 26의 첫 물결(바탕 × 0.88)보다 작지 않다 (메인 12-24 밤). 26 값은 여기 적어 둔다. 낙뢰만 24판의 60 (사용자 12-26).
func test_bare_reach_is_not_smaller_than_build_26() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	for row: Array in [[GW, &"tap", "radius", 180.0], [GW, &"dash", "width", 110.0], [GW, &"charge", "splash_radius", 60.0 / 0.88], [GW, &"counter", "radius", 250.0],
			[SA, &"dash", "width", 120.0], [SA, &"charge", "max_radius", 320.0], [SA, &"charge", "min_radius", 160.0], [SA, &"counter", "radius", 260.0]]:
		var bare := float(g.scaled_def(_build(row[0]).hero.kit.get(row[1]) as SkillDef).get(row[2]))  # 크기는 넓게 패로만 자란다 (30)
		assert_float(bare).override_failure_message("%s %.1f" % [row[1], bare]).is_greater_equal(float(row[3]) * 0.88 - 0.01)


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
				var u := _card(hero, id)  # 짝패(32)는 PairCards가 내놓는다
				assert_bool(u.weight > 0.0 or u.pair.size() == 2).override_failure_message("%s → %s" % [s.id, id]).is_true()


# --- 큰 나비: 벌레 패 두 장부터 (메인 12-24)

func test_pile_starts_with_the_second_worm_card() -> void:
	for row: Array in [[{}, false], [{&"critter_more": 1}, false], [{&"critter_more": 2}, true], [{&"critter_more": 1, &"critter_long": 1}, true], [{&"critter_long": 1}, false],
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


## 한 놈 물기: 문 적이 화면 밖으로 나가면 700 안이라도 놓고, 새로 고르는 것은 화면 안의 적만. 이 패가 없는 벌레는 예전 그대로 먼 적도 찾는다.
func test_one_target_lets_go_off_the_screen() -> void:
	for on: bool in [true, false]:
		enemies.clear()
		var rb := _build(SA, {&"major_focus": 1} if on else {})
		var cam := Camera2D.new()
		add_child(cam)
		cam.make_current()
		cam.global_position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 200.0, 0)  # 왼쪽 끝이 -200
		cam.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		var big := _foe(Vector2(120, 0), preload("res://data/enemies/waegun_heavy.tres"))
		var tap := rb.hero.kit.tap as CritterSkill
		ctx.skill = tap
		var w := tap.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, 9)
		add_child(w)
		w.set_physics_process(false)
		w.global_position = Vector2.ZERO
		assert_object(w.pick_target()).is_same(big)
		big.global_position = Vector2(-300, 0)
		assert_object(w.pick_target()).is_same(null if on else big)
		if on:
			var small := _foe(Vector2(150, 0), SOLDIER)
			assert_object(w.pick_target()).is_same(small)
		cam.free()
		w.free()


## 한 놈 물기의 벌레는 중장병을 마지막 한 입에도 움찔하게 하지 않는다. 다른 벌레의 마지막 한 입은 예전 그대로.
func test_one_target_never_flinches_a_heavy() -> void:
	for on: bool in [true, false]:
		var rb := _build(SA, {&"major_focus": 1} if on else {})
		var heavy := _foe(Vector2(60, 0), preload("res://data/enemies/waegun_heavy.tres"))
		var w := (rb.hero.kit.tap as CritterSkill).make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, 1)
		add_child(w)
		w.set_physics_process(false)
		assert_bool(w.is_last_bite()).is_true()
		assert_bool(CritterBite.soft(w, heavy)).is_equal(on)
		w.free()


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
