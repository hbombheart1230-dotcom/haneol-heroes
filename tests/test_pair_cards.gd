extends GdUnitTestSuite
## 짝패 (32, 메인 12-25): 완성한 기술의 짝에 점이 있어야 손에 뜨고, 고를 때까지 세 번, 한 손에 하나. 고르면 앞 기술이 뒷 기술을 부른다.


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _card(b: RunBuild, slot: StringName, row: StringName) -> UpgradeDef:
	return b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0]


func _finish(b: RunBuild, slot: StringName) -> void:
	for i in SkillRows.full():
		b.apply(_card(b, slot, &"wide"))
		b.apply(_card(b, slot, &"many"))


func test_pair_cards_exist_for_yi() -> void:
	var b := _build()
	var pairs := b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.pair.size() == 2)
	assert_int(pairs.size()).is_equal(2)
	for u: UpgradeDef in pairs:
		assert_float(u.weight).is_equal(0.0)
		assert_int(u.line.replace(" ", "").length()).override_failure_message(u.line).is_less_equal(12)
		assert_bool(b.hero.upgrade_pool.synergies.any(func(s: SynergyDef) -> bool: return s.needs.has(u.id))).is_true()


func test_pair_needs_a_finished_caller_and_a_point_on_the_partner() -> void:
	var b := _build()
	assert_int(PairCards.ready(b, {}).size()).is_equal(0)
	_finish(b, &"dash")
	assert_int(PairCards.ready(b, {}).size()).is_equal(0)  # 칼바람에 점이 없다
	b.apply(_card(b, &"charge", &"wide"))
	var ok := PairCards.ready(b, {})
	assert_int(ok.size()).is_equal(1)
	assert_str(String(ok[0].id)).is_equal("pair_wave")
	assert_int(PairCards.ready(b, {&"pair_wave": 1}).size()).is_equal(0)  # 이미 골랐다


func test_pair_shows_three_times_one_per_hand() -> void:
	var b := _build()
	_finish(b, &"dash")
	b.apply(_card(b, &"charge", &"many"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stacks := {}
	for i in PairCards.SHOWN:
		var hand: Array[UpgradeDef] = [_card(b, &"tap", &"wide"), _card(b, &"tap", &"many"), _card(b, &"counter", &"wide")]
		assert_object(PairCards.mix(b, stacks, hand, rng)).is_not_null()
		assert_int(hand.filter(func(u: UpgradeDef) -> bool: return u.pair.size() == 2).size()).is_equal(1)
	var hand2: Array[UpgradeDef] = [_card(b, &"tap", &"wide")]
	assert_object(PairCards.mix(b, stacks, hand2, rng)).is_null()


func test_picking_the_pair_turns_on_its_call() -> void:
	SynergyState.reset()
	var b := _build()
	b.apply(b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"pair_wave")[0])
	assert_bool(SynergyState.is_active(&"yi_pair_wave")).is_true()
	SynergyState.reset()


func _effect(b: RunBuild, id: StringName) -> SynergyEffect:
	return b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == id)[0].effect


func test_call_fires_only_from_the_trigger_skill() -> void:
	var b := _build()
	var eff := _effect(b, &"yi_pair_dragon") as SynergyCall
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.skill = b.hero.kit.counter
	assert_object(eff.call_def(ctx)).is_same(b.hero.kit.tap)
	ctx.skill = b.hero.kit.tap
	assert_object(eff.call_def(ctx)).is_null()


func test_shade_stands_clear_of_the_hero_and_picks_the_strongest() -> void:
	var p := HeroShade.plan(Vector2.ZERO, Vector2.RIGHT, 300.0, 90.0, Vector2(300, 0), [])
	assert_float((p[0] as Vector2).distance_to(Vector2(300, 0))).is_greater_equal(HeroShade.GAP - 0.01)
	assert_object(p[1]).is_null()
	assert_float(HeroShade.STRONG_K).is_greater(1.0)
	var total := HeroShade.APPEAR + HeroShade.RUN + HeroShade.BREATH + HeroShade.CUT + HeroShade.FADE
	assert_float(total).is_between(0.7, 0.9)


func test_trail_form_gives_the_dash_a_shade() -> void:
	var b := _build()
	var trail: UpgradeDef = b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_trail")[0]
	assert_float((b.hero.kit.dash as PadoSkill).shade_ratio).is_equal(0.0)
	assert_object((b.hero.kit.dash as PadoSkill).shade_data).is_not_null()
	b.apply(trail)
	assert_float((b.hero.kit.dash as PadoSkill).shade_ratio).is_greater(0.0)
