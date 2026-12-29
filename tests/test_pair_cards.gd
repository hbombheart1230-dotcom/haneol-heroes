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


func test_call_fires_only_from_the_trigger_skill() -> void:
	var b := _build()
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_wave")[0].effect as SynergyCall
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.skill = b.hero.kit.dash
	assert_object(eff.call_def(ctx)).is_same(b.hero.kit.charge)
	ctx.skill = b.hero.kit.tap
	assert_object(eff.call_def(ctx)).is_null()


func test_shade_stands_clear_of_the_hero_and_picks_the_strongest() -> void:
	var p := HeroShade.plan(Vector2.ZERO, Vector2.RIGHT, 300.0, 90.0, Vector2(300, 0), [])
	assert_float((p[0] as Vector2).distance_to(Vector2(300, 0))).is_greater_equal(HeroShade.GAP - 0.01)
	assert_object(p[1]).is_null()
	assert_float(HeroShade.STRONG_K).is_greater(1.0)
	var total := HeroShade.APPEAR + HeroShade.RUN + HeroShade.BREATH + HeroShade.CUT
	assert_float(total).is_between(0.7, 0.9)
	assert_float(HeroShade.FADE).is_less(HeroShade.CUT)  # 베는 동작 안에서 옅어진다
	var near := Vector2(70, 0)  # 몸 그림만 APART까지 더 떨어진다. 이미 멀면 그대로
	assert_vector(near + HeroShade.apart(near, Vector2.ZERO, Vector2.RIGHT)).is_equal_approx(Vector2(HeroShade.APART, 0), Vector2.ONE * 0.01)
	assert_vector(HeroShade.apart(Vector2(300, 0), Vector2.ZERO, Vector2.RIGHT)).is_equal(Vector2.ZERO)
	assert_vector(HeroShade.apart(Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)).is_equal(Vector2(-HeroShade.SHIFT, 0))  # 겹쳐 서면 달려온 쪽으로


## 분신의 획이 말없이 안 그려지던 일이 다시 없게: 그리는 데 드는 붓 그림과 시간 값이 정본 자료에 있다.
func test_shade_slash_has_its_brush() -> void:
	var dash := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.dash as PadoSkill
	assert_object(dash.vfx_impact).is_not_null()
	assert_object(dash.vfx_impact.strip).is_not_null()
	assert_object(YiFinisherFrame.get_default().swing_hit).is_not_null()


func test_trail_form_gives_the_dash_a_shade() -> void:
	var b := _build()
	var trail: UpgradeDef = b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_trail")[0]
	assert_float((b.hero.kit.dash as PadoSkill).shade_ratio).is_equal(0.0)
	assert_object((b.hero.kit.dash as PadoSkill).shade_data).is_not_null()
	b.apply(trail)
	assert_float((b.hero.kit.dash as PadoSkill).shade_ratio).is_greater(0.0)


## 카드 글대로 실제로 일어난다: 파도격이 나가면 칼바람 부름이 돌아오고, 잠금(3초) 안엔 다시 안 부르고, 다른 기술은 안 부른다.
func test_wave_call_really_returns_a_charge_run_then_locks() -> void:
	var b := _build()
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_wave")[0].effect as SynergyCall
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.skill = b.hero.kit.dash
	var run := eff.on_cast(ctx, 1.0)
	assert_object(run).is_not_null()
	assert_bool(run is SynergyEcho.EchoRun).is_true()
	assert_object(eff.on_cast(ctx, 1.0)).is_null()  # 잠금 안
	ctx.skill = b.hero.kit.tap
	assert_object(eff.on_cast(ctx, 1.0)).is_null()


## 짝패가 부른 칼바람은 영웅이 쓰던 칼바람을 끊지 않고 (그 칼질의 남은 칼이 버려져 짝패를 고르면 약해졌다), 제자리·무적도 안 건다.
func test_called_blade_storm_does_not_cancel_the_heros_own() -> void:
	var p: Player = auto_free(Player.new())
	var s := BladeStormSkill.new()
	var own := SkillContext.new()
	own.player = p
	var run := YiStormRun.begin(own, s, Vector2.ZERO, Vector2.RIGHT, 1.0)
	var called := SynergyEcho.fresh(own, s)
	var echo := YiStormRun.begin(called, s, Vector2(5, 0), Vector2.RIGHT, 1.0)
	assert_bool(run.cancelled).is_false()
	assert_object(p.get_meta(YiStormRun.META)).is_same(run)  # 영웅의 진행이 그대로 이름표를 쥐고 있다
	assert_bool(echo.left).is_true()
	assert_vector(called.origin).is_equal(Vector2(5, 0))
	run.cancel()


## 거꾸로: 부른 칼바람이 도는 중에 영웅이 칼바람을 써도 부른 것은 끊기지 않고, 영웅 것이 이름표를 쥔다.
func test_hero_blade_storm_does_not_cancel_the_called_one() -> void:
	var p: Player = auto_free(Player.new())
	var s := BladeStormSkill.new()
	var base := SkillContext.new()
	base.player = p
	var called := SynergyEcho.fresh(base, s)
	var echo := YiStormRun.begin(called, s, Vector2(5, 0), Vector2.RIGHT, 1.0)
	var own := SkillContext.new()
	own.player = p
	var run := YiStormRun.begin(own, s, Vector2.ZERO, Vector2.RIGHT, 1.0)
	assert_bool(echo.cancelled).is_false()
	assert_object(p.get_meta(YiStormRun.META)).is_same(run)
	run.cancel()
