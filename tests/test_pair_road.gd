extends TrailDamageRig
## 짝패 '벼락 길'의 틀과 몫 (32): 벽력돌파를 완성하고 낙뢰에 점이 있으면 뜨고, 고르면 돌파가 낙뢰를 부른다. 짝이 없는 완성과 견준다.


func _row(b: RunBuild, slot_name: StringName, row: StringName) -> UpgradeDef:
	return b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot_name)[0]


func test_card_comes_after_the_finished_dash_and_turns_the_call_on() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, cards)
	assert_array(PairCards.ready(rb, {})).is_empty()  # 낙뢰에 점이 없다
	rb.apply(_row(rb, &"charge", &"many"))
	var ok := PairCards.ready(rb, {})
	assert_int(ok.size()).is_equal(1)
	assert_str(String(ok[0].id)).is_equal("pair_road")
	assert_int(ok[0].line.replace(" ", "").length()).is_less_equal(12)
	rb.apply(ok[0])
	assert_bool(SynergyState.is_active(&"gw_pair_road")).is_true()


func test_calls_once_in_three_seconds_and_only_from_the_dash() -> void:
	var rb := _build(GW, {&"pair_road": 1})
	ctx.skill = rb.hero.kit.tap
	SynergyState.on_cast(ctx, 1.0)
	assert_object(SynergyThunderRoad.take(ctx)).is_null()
	ctx.skill = rb.hero.kit.dash
	SynergyState.on_cast(ctx, 1.0)
	var bolt := SynergyThunderRoad.take(ctx)
	assert_int(bolt.damage).is_less((rb.hero.kit.dash as ThunderTrailSkill).damage)
	assert_object(SynergyThunderRoad.take(ctx)).is_null()  # 한 번만 꺼낸다
	SynergyState.on_cast(ctx, 1.0)
	assert_object(SynergyThunderRoad.take(ctx)).is_null()  # 3초 동안은 다시 안 부른다


func test_nothing_falls_or_hits_beyond_340() -> void:
	var rb := _build(GW)
	var far := _foe(Vector2(-600, 0), SOLDIER)
	var near := _foe(Vector2(-200, 0), SOLDIER)
	ThunderRoad.strike(rb.hero.kit.charge, ctx, Vector2(-600, 0), Vector2.ZERO, 5, 0.1, 0.1)
	for i in 80:
		await get_tree().physics_frame
	assert_int(int(far.get_meta(&"n"))).is_equal(0)
	assert_int(int(near.get_meta(&"n"))).is_greater(0)


@warning_ignore("unused_parameter")
func test_pair_adds_a_little_to_the_finished_dash(timeout := 900000) -> void:
	SkillGrowthData.mode = 0
	var tight := []
	var broad := []
	for i in 10:
		var x := -240.0 + 24.0 * i
		tight.append([Vector2(x, (30.0 + 12.0 * (i % 3)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
		broad.append([Vector2(x, (110.0 + 40.0 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
	for few: bool in [true, false]:
		cards = CARDS.duplicate()
		cards.merge({&"bolt_more": 1} if few else {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1})
		var k := {}
		var rows := [["흩어진 떼 열", broad], ["뭉친 떼 열", tight], ["대장과 떼", [[Vector2(-100, 45), BOSS]] + tight]]
		for row: Array in rows if few else rows.slice(0, 1):  # 낙뢰를 다 키워도 몫은 같다
			var full := await _total(&"", row[1])
			var pair := await _total(&"pair_road", row[1])
			k[row[0]] = float(pair) / maxi(full, 1)
			print("[form-dmg] pair_road 낙뢰 %s %s 완성 %d 짝 %d %.2f배" % ["한 장" if few else "완성", row[0], full, pair, k[row[0]]])
		assert_float(k["흩어진 떼 열"]).is_between(1.0, 1.15)
		if not few:
			break
		spots = 8  # 수치를 바꾸면 24로 다시 잰다 (12-26, 93eabfc3: 1.11배)
		var with_pair := await _on_boss(&"pair_road")
		var alone := await _on_boss(&"")
		k["대장 하나"] = float(_sum(with_pair)) / maxi(_sum(alone), 1)
		pinned = true  # 움직이는 대장은 어느 타를 피하나에 따라 1.17~1.30배로 흔들렸다 (test_final_bolt와 같게, 12-27)
		var still := [[Vector2(-105, 52), BOSS]]
		var alone_hit := await _total(&"", still)
		var pair_hit := await _total(&"pair_road", still)
		pinned = false
		k["다 맞음"] = float(pair_hit) / maxi(alone_hit, 1)
		print("[form-dmg] pair_road 붙든 대장 완성 %d 짝 %d" % [alone_hit, pair_hit])
		print("[form-dmg] pair_road 낙뢰 한 장 대장 하나 %.2f배 · 다 맞은 자리 %.2f배" % [k["대장 하나"], k["다 맞음"]])
		assert_float(k["뭉친 떼 열"]).is_between(1.0, 1.15)
		assert_float(k["다 맞음"]).is_between(1.05, 1.25)
		if spots >= 24:
			assert_float(k["대장 하나"]).is_between(1.05, 1.25)
	cards = CARDS


## 하늘 벼락에는 벽력돌파의 졸병 채움이 안 곱해진다 (좁아진 것은 길뿐): 채움이 있든 없든 같은 피해.
func test_the_dash_fill_does_not_reach_the_road() -> void:
	var got := []
	for fill: float in [1.0, 2.0]:
		enemies.clear()
		var rb := _build(GW, CARDS)
		var dash := (rb.hero.kit.dash as SkillDef).duplicate() as SkillDef
		dash.soldier_fill = PackedFloat32Array([fill, fill, fill, fill, fill])
		ctx.skill = dash
		var foe := _foe(Vector2(-60, 0), SOLDIER)
		ThunderRoad.strike(rb.hero.kit.charge, ctx, Vector2(-200, 0), Vector2.ZERO, 5, 0.1, 0.1)
		for i in 80:
			await get_tree().physics_frame
		got.append(int(foe.get_meta(&"raw")))
	assert_int(got[0]).is_greater(0)
	assert_int(got[1]).is_equal(got[0])
