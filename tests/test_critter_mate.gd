extends CardsV4Rig
## 풀벌레 변형의 짝나비 (38): '더 많이'를 다 채우고 변형을 골라도 앉은 나비가 줄어 보이지 않는다. 피해와 맞은 횟수는 짝나비가 있든 없든 하나도 다르지 않다.

const FULL := {&"critter_more": 3, &"critter_long": 3}


var _now := [0.0]


func after_test() -> void:
	EnemyAttack.clock = Callable()
	super()


## foe = 떼 · 대장 · 무너진 대장. 한 번 부르고 6초: [맞은 횟수, 피해, 0.15초의 큰 벌레, 0.15초의 짝나비, 한꺼번에 앉은 가장 많은 수, 가장 많던 짝나비]
func _cast(form: StringName, foe: String, shown: bool) -> Array:
	enemies.clear()
	var rb := _build(SA, FULL)
	rb.apply(_card(rb.hero, form))
	if foe != "떼":
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		if foe == "무너진 대장":  # 이 동안은 벌레를 못 턴다
			boss.set_meta(BossBreak.UNTIL, INF)
	else:
		for i in 10:
			_foe(Vector2.from_angle(TAU * i / 10.0 + 0.2) * (110.0 + 85.0 * (i % 2)), SOLDIER)
	if shown:
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	seed(3)
	_tick_clock()
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	tap.cast(ctx, 0.0)
	var at := [0, 0]
	var most := 0
	var sat := 0
	for i in 360:
		await get_tree().physics_frame
		_now[0] += 1.0 / 60.0
		CritterSwat.tick(enemies[0])
		BossShake.tick(enemies[0])
		var mates := _alive(CritterMate.SITTING)
		most = maxi(most, _alive(CritterSkill.GROUP) + mates)
		sat = maxi(sat, mates)
		if i == 9:  # 대장이 처음 털기 (0.25초) 전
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
	return [n, raw, at[0], at[1], most, sat]


## 털기의 시계를 물리 틱에 맞춘다 (느린 기계에서도 같은 틱에 턴다).
func _tick_clock() -> void:
	_now = [100.0]
	var now := _now
	EnemyAttack.clock = func() -> float: return now[0]


func _alive(group: StringName) -> int:
	return get_tree().get_nodes_in_group(group).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


func test_mates_fill_the_seats_and_change_no_damage() -> void:
	SkillGrowthData.mode = 0
	for form: StringName in [&"critter_flutter", &"major_focus"]:
		for foe: String in ["떼", "대장", "무너진 대장"]:
			var with: Array = await _cast(form, foe, true)
			var without: Array = await _cast(form, foe, false)
			print("[critter-mate] %s|%s|%s|%s" % [form, foe, with, without])
			assert_array(with.slice(0, 2)).override_failure_message("%s %s" % [form, foe]).is_equal(without.slice(0, 2))
			assert_int(without[3]).is_equal(0)
			if form == &"critter_flutter":
				assert_int(with[2] + with[3]).is_equal(CritterMate.SHOWN)
				assert_int(with[4]).is_equal(CritterMate.SHOWN)
			elif foe == "무너진 대장":  # 물결이 지난 빈 자리를 채운다
				assert_int(with[5]).is_greater(0)
				assert_int(with[4]).is_less_equal(CritterMate.SHOWN_PREY)


## 연달아 불러도 앞서 부른 짝나비가 겹쳐 쌓이지 않는다.
func test_a_second_call_does_not_pile_up() -> void:
	var rb := _build(SA, FULL)
	rb.apply(_card(rb.hero, &"critter_flutter"))
	_foe(Vector2(110, 0), HEAVY)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	for i in 3:
		tap.cast(ctx, 0.0)
		for k in 15:
			await get_tree().physics_frame
		assert_int(_alive(CritterSkill.GROUP) + _alive(CritterMate.SITTING)).is_equal(CritterMate.SHOWN)


## 대장이 큰 벌레를 털어 내면 그 짝나비도 함께 몸에서 튕겨 나가 사라진다. 다른 벌레의 짝은 그대로 (메인 12-30).
func test_a_shaken_worm_takes_its_mates_along() -> void:
	var rb := _build(SA, FULL)
	rb.apply(_card(rb.hero, &"critter_flutter"))
	var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	tap.cast(ctx, 0.0)
	for i in 30:
		await get_tree().physics_frame
	var worms := get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(c: SummonCritter) -> bool: return not c.is_queued_for_deletion() and not c.mates.is_empty())
	assert_int(worms.size()).is_greater(1)
	var worm := worms[0] as SummonCritter
	var mine := worm.mates.duplicate()
	var rest := _alive(CritterMate.SITTING) - mine.size()
	var was: float = (mine[0].global_position + mine[0]._sit).distance_to(boss.global_position)
	worm.swatted()
	for i in 12:
		await get_tree().physics_frame
	assert_float(mine[0].global_position.distance_to(boss.global_position)).is_greater(was + 30.0)
	for i in 30:
		await get_tree().physics_frame
	for m: Variant in mine:
		assert_bool(is_instance_valid(m)).is_false()
	assert_int(_alive(CritterMate.SITTING)).is_equal(rest)


## 한 놈 물기: 물결을 기다리는 사이 다시 부르면 앞 부름의 짝나비는 안 온다.
func test_a_second_call_drops_the_waiting_mates() -> void:
	var rb := _build(SA)
	rb.apply(_card(rb.hero, &"major_focus"))
	_foe(Vector2(110, 0), UnframedBoss.of(BOSS)).set_meta(BossBreak.UNTIL, INF)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	tap.cast(ctx, 0.0)
	for i in 30:
		await get_tree().physics_frame
	tap.cast(ctx, 0.0)
	for i in 55:  # 앞 부름의 때 (1.2초)는 지났고 뒤 부름의 때는 아직
		await get_tree().physics_frame
	assert_int(_alive(CritterMate.SITTING)).is_equal(0)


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


## 39: 한 놈 물기의 대장 몫을 올려도 절반 규칙은 그대로 탄다. 정예가 받는 한 입의 절반을 넘지 않는다. (떨쳐 내기와 큰 나비 상한은 test_sa_forms)
func test_prey_still_halves_on_a_boss() -> void:
	var raw := {}
	for foe: EnemyData in [BOSS, preload("res://data/enemies/elite_warrior_captain.tres")]:
		enemies.clear()
		var rb := _build(SA, {&"major_focus": 1})
		var s := rb.hero.kit.tap as CritterSkill
		assert_float(s.boss_bite_scale).is_equal(0.5)
		var e := _foe(Vector2(120, 0), foe)
		var bites: Array[int] = []
		e.health.damaged.connect(func(_e: Node, _t: HealthActionType.Enum, a: int, _i: int, _m: float, _ap: int) -> void: bites.append(a))
		ctx.skill = s
		CritterForms._prey(s, ctx)
		for i in 120:
			await get_tree().physics_frame
		assert_int(bites.size()).is_greater(0)
		raw[foe] = bites.max()
		if foe == BOSS:
			assert_int(raw[foe]).is_equal(roundi(s.damage * s.bite_scale * s.prey_ratio * 0.5 * s.prey_to_boss))
	var got := raw.values()
	assert_int(got[0] * 2).is_less_equal(got[1])
