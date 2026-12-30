extends CardsV4Rig
## 풀벌레 변형의 짝나비 (38): '더 많이'를 다 채우고 변형을 골라도 앉은 나비가 줄어 보이지 않는다. 피해와 맞은 횟수는 짝나비가 있든 없든 하나도 다르지 않다.

const FULL := {&"critter_more": 3, &"critter_long": 3}


## 한 번 부르고 6초: [맞은 횟수, 피해, 0.5초의 큰 벌레, 0.5초의 짝나비, 한꺼번에 보인 가장 많은 수]
func _cast(form: StringName, boss: bool, shown: bool) -> Array:
	enemies.clear()
	var rb := _build(SA, FULL)
	rb.apply(_card(rb.hero, form))
	if boss:
		_foe(Vector2(110, 0), UnframedBoss.of(BOSS))
	else:
		for i in 10:
			_foe(Vector2.from_angle(TAU * i / 10.0 + 0.2) * (110.0 + 85.0 * (i % 2)), SOLDIER)
	if shown:
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	seed(3)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	tap.cast(ctx, 0.0)
	var at := [0, 0]
	var most := 0
	for i in 360:
		await get_tree().physics_frame
		CritterSwat.tick(enemies[0])
		BossShake.tick(enemies[0])
		var mates := _alive(CritterMate.SITTING)
		most = maxi(most, _alive(CritterSkill.GROUP) + mates)
		if i == 30:
			at = [_alive(CritterSkill.GROUP), mates]
	assert_int(_alive(CritterMate.SITTING)).is_equal(0)  # 큰 벌레와 함께 사라진다
	var n := 0
	var raw := 0
	for e: Enemy in enemies:
		n += int(e.get_meta(&"n"))
		raw += int(e.get_meta(&"raw"))
		e.free()
	VfxRng.reset()
	player.free()
	return [n, raw, at[0], at[1], most]


func _alive(group: StringName) -> int:
	return get_tree().get_nodes_in_group(group).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


func test_mates_fill_the_seats_and_change_no_damage() -> void:
	SkillGrowthData.mode = 0
	for form: StringName in [&"critter_flutter", &"major_focus"]:
		for boss: bool in [false, true]:
			var with: Array = await _cast(form, boss, true)
			var without: Array = await _cast(form, boss, false)
			print("[critter-mate] %s|%s|%s|%s" % [form, "대장" if boss else "떼", with, without])
			assert_array(with.slice(0, 2)).override_failure_message("%s %s" % [form, boss]).is_equal(without.slice(0, 2))
			assert_int(without[3]).is_equal(0)
			if form == &"critter_flutter":
				assert_int(with[2] + with[3]).is_equal(CritterMate.SHOWN)
				assert_int(with[4]).is_less_equal(10)


## 큰 벌레가 먼저 사라지면 짝나비는 남은 벌레에게 옮겨 붙는다.
func test_a_mate_finds_the_next_worm() -> void:
	var rb := _build(SA, FULL)
	rb.apply(_card(rb.hero, &"critter_flutter"))
	_foe(Vector2(110, 0), HEAVY)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	tap.cast(ctx, 0.0)
	var mates := get_tree().get_nodes_in_group(CritterMate.SITTING)
	assert_int(mates.size()).is_greater(0)
	var m := mates[0] as CritterMate
	var was := m.lead
	was.free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_object(m.lead).is_not_null()
	assert_bool(m.lead.mates.has(m)).is_true()
