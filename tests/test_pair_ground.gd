extends CardsV4Rig
## 짝패 '무너지는 땅' (32): 정복자가 가른 땅에 뇌진격을 쳐야만 일어난다. 솟는 판 위의 적이 한 번씩.

const DT := 1.0 / 60.0
const FULL := {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1, &"conq_power": 3, &"conq_wide": 3, &"major_restamp": 1}

var _dealt := 0


func _cast(rb: RunBuild, slot: StringName, runs: Array) -> void:
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot) as SkillDef)
	ctx = _fresh()
	ctx.skill = d
	var pair := SynergyState.on_cast(ctx, 1.0)
	runs.append(d.cast(ctx, 1.0))
	if pair:
		runs.append(pair)


## 시전마다 새 맥락 (SkillFlow와 같다). 적·그림·영웅은 그대로.
func _fresh() -> SkillContext:
	var c := SkillContext.new()
	for k: StringName in [&"player", &"world", &"fx", &"enemy_source", &"hit_stop_enabled"]:
		c.set(k, ctx.get(k))
	return c


func _run(runs: Array, n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		for r: SkillRun in runs:
			if r and not r.finished:
				r.tick(DT)
		for e: Enemy in enemies:
			BossShake.tick(e)


func _layer() -> void:
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)


func _art(kind: Script) -> Array:
	return ctx.fx.get_parent().find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n.get_script() == kind)


## 판정의 판 다섯이 잇달아 (하나 → 둘 → 가장 큰 둘) 한 덩어리로, 모두 친 자리에서 340 안. 모든 자리에 임자가 있고 그 자리는 그 판의 그림 안.
func test_five_plates_in_three_beats_cover_the_ground() -> void:
	for from: Vector2 in [Vector2.ZERO, Vector2(-130, 50), Vector2(-200, 0), Vector2(0, 260)]:
		var plates := BrokenGround.plan(270.0, from)
		assert_array(plates.map(func(p: BrokenGround.Plate) -> int: return p.beat)).is_equal([0, 1, 1, 2, 2])
		assert_float(plates[-1].when).is_less(0.2)
		var size := func(p: BrokenGround.Plate) -> float:
			var a := 0.0
			for i in p.shape.size():
				a += p.shape[i].cross(p.shape[(i + 1) % p.shape.size()])
			return absf(a) * 0.5
		assert_float(minf(size.call(plates[3]), size.call(plates[4]))).is_greater(size.call(plates[0]))
		for p in plates:
			assert_bool(Geometry2D.is_point_in_polygon(p.at, p.shape)).is_true()
			for v in p.shape:
				assert_float(v.distance_to(from)).is_less_equal(StrongestFoe.PICK)
		for i in 60:
			var at := Vector2.from_angle(i * 2.4) * 235.0 * sqrt(i / 60.0)
			if at.distance_to(from) > 325.0:
				continue
			var own := BrokenGround.owner(plates, at)
			var near := Geometry2D.is_point_in_polygon(at, own.shape)
			for j in own.shape.size():
				near = near or Geometry2D.get_closest_point_to_segment(at, own.shape[j], own.shape[(j + 1) % own.shape.size()]).distance_to(at) <= 8.0
			assert_bool(near).is_true()
	assert_array(BrokenGround.plan(270.0, Vector2(590, 0))).is_empty()


## 무너져 내린 판에 뒤늦게 들어온 적은 안 맞는다.
func test_late_comer_on_a_fallen_plate_is_safe() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"counter", runs)
	await _run(runs, 60)
	player.global_position = Vector2(-200, 0)
	var c := _fresh()
	c.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.tap)
	var run := SynergyState.on_cast(c, 1.0) as SynergyBrokenGround.BreakRun
	while run._t < BrokenGround.FALL_AT + 0.02:
		await _run([run], 1)
	var late := _foe(Vector2(-190, 10), SOLDIER)
	await _run([run], 40)
	assert_int(int(late.get_meta(&"n"))).is_equal(0)


func test_card_needs_the_finished_quake_and_a_conqueror_card() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1})
	assert_bool(PairCards.ready(rb, {}).any(func(u: UpgradeDef) -> bool: return u.id == &"pair_ground")).is_false()
	rb.apply(_card(rb.hero, &"conq_wide"))
	var ok := PairCards.ready(rb, {}).filter(func(u: UpgradeDef) -> bool: return u.id == &"pair_ground")
	assert_int(ok.size()).is_equal(1)
	assert_int(ok[0].line.replace(" ", "").length()).is_less_equal(12)
	rb.apply(ok[0])
	assert_bool(SynergyState.is_active(&"gw_pair_ground")).is_true()


func test_nothing_without_cracked_ground_and_once_per_ground() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"tap", runs)
	assert_int(runs.size()).is_equal(1)
	_cast(rb, &"counter", runs)
	await _run(runs, 60)
	assert_int(_art(GwQuakeGround).size()).is_equal(1)
	assert_int((_art(GwQuakeGround)[0] as GwQuakeGround)._over_n).is_equal(0)  # 둘레의 물건을 찾아 보았다 (여기는 없다)
	_cast(rb, &"tap", runs)
	await _run(runs, 20)
	assert_int(_art(GwLiftedGround).size()).is_equal(1)  # 부른 땅에 그림이 있다
	assert_object((_art(GwLiftedGround)[0] as Node).get_child(-1)).is_instanceof(GwSlabThings)  # 못 피한 물건은 땅 그물 위에
	assert_dict(SynergyBrokenGround.mark(player)).is_empty()
	await _run(runs, 90)
	assert_int(_art(GwLiftedGround).size()).is_equal(0)
	_cast(rb, &"tap", runs)
	await _run(runs, 20)
	assert_int(_art(GwLiftedGround).size()).is_equal(0)


func test_ground_waits_five_seconds_then_closes() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"counter", runs)
	await _run(runs, 240)
	assert_int(_art(GwQuakeGround).size()).is_equal(1)
	assert_dict(SynergyBrokenGround.mark(player)).is_not_empty()
	await _run(runs, 140)
	assert_dict(SynergyBrokenGround.mark(player)).is_empty()
	assert_int(_art(GwQuakeGround).size()).is_equal(0)


## 졸병도 대장도 피해만, 자리는 그대로. 땅 밖의 적과 340 밖의 적은 안 맞는다. 내려찍고 0.2초 안에 다 맞는다.
func test_who_is_hit() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"counter", runs)
	await _run(runs, 60)
	player.global_position = Vector2(-200, 0)
	var near := _foe(Vector2(-150, 60), SOLDIER)
	var boss := _foe(Vector2(100, 0), BOSS)
	var away := _foe(Vector2(190, 0), SOLDIER)  # 땅 위지만 영웅에게서 390
	var out := _foe(Vector2(-200, 300), SOLDIER)
	var called := [ctx]
	var q := SkillGrowthData.get_default().scaled_def(rb.hero.kit.tap) as QuakeSkill
	called[0] = _fresh()
	called[0].skill = q
	var run := SynergyState.on_cast(called[0], 1.0)
	assert_object(run).is_not_null()
	await _run([run], 21)  # 뛰어오름 0.12초 + 물결
	assert_int(int(near.get_meta(&"n"))).is_equal(1)
	assert_int(int(boss.get_meta(&"n"))).is_equal(1)
	await _run([run], 50)
	assert_int(int(near.get_meta(&"n"))).is_equal(1)
	assert_vector(near.global_position).is_equal(Vector2(-150, 60))
	assert_int(int(boss.get_meta(&"n"))).is_equal(1)
	assert_int(int(away.get_meta(&"n"))).is_equal(0)
	assert_int(int(out.get_meta(&"n"))).is_equal(0)
	assert_vector(boss.global_position).is_equal(Vector2(100, 0))


## 두 기술을 이어 쓴 총 피해: 두 줄 가득 완성에 견줘 짝이 더하는 몫.
func _total(pair: bool, foes: Array, step: Vector2) -> int:
	for e: Variant in enemies:
		if is_instance_valid(e):
			e.free()
	enemies.clear()
	if is_instance_valid(player):
		player.free()
	SynergyState.reset()
	var all := FULL.duplicate()
	if pair:
		all[&"pair_ground"] = 1
	var rb := _build(GW, all)
	_layer()
	_dealt = 0
	for f in foes:
		var e := _foe(f[0], f[1])
		if e.data.is_boss:
			e.target = player
			e.set_physics_process(true)
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void: _dealt += applied)
	VfxRng.seed_for_test(3)
	seed(3)
	var runs := []
	_cast(rb, &"counter", runs)
	await _run(runs, 70)
	player.global_position += step
	_cast(rb, &"tap", runs)
	await _run(runs, 100)
	VfxRng.reset()
	return _dealt


func test_pair_adds_a_little_to_both_finished_rows() -> void:
	SkillGrowthData.mode = 0
	var crowd := []
	for i in 12:
		crowd.append([Vector2.from_angle(TAU * i / 12.0) * (70.0 + 50.0 * (i % 4)), SOLDIER])
	var sum := {}
	for k in 4:
		var turn := TAU * k / 4.0 + 0.4
		for row: Array in [["대장 하나", [[Vector2(110, 0).rotated(turn), BOSS]]], ["떼", crowd]]:
			for pair: bool in [false, true]:
				var key := "%s %s" % [row[0], pair]
				sum[key] = int(sum.get(key, 0)) + await _total(pair, row[1], Vector2(60, 0).rotated(turn + 2.0))
	var boss := float(sum["대장 하나 true"]) / maxi(sum["대장 하나 false"], 1)
	var mob := float(sum["떼 true"]) / maxi(sum["떼 false"], 1)
	print("[form-dmg] pair_ground 대장 %.2f배 떼 %.2f배 %s" % [boss, mob, sum])
	assert_float(boss).is_between(1.05, 1.25)
	assert_float(mob).is_between(1.0, 1.15)


func _lifted(from: Vector2, mark: float, things: Array[Rect2] = []) -> GwLiftSlab:
	var p := GwLiftSlab.new(290.0, mark)
	while p.step():
		pass
	p.aim(from, BrokenGround.plan(270.0, from))
	p.bake(things)
	return p


## 한 덩이로 (37): 어디서 치든 둘레가 하나이고, 판정이 닿는 땅만, 땅 대부분이 함께 들린다.
func test_the_ground_lifts_as_one_lump() -> void:
	for from: Vector2 in [Vector2.ZERO, Vector2(-130, 50), Vector2(0, 260)]:
		for n in 8:
			var plan := _lifted(from, n / 8.0 + 0.01)
			assert_object(plan.mesh).is_not_null()
			var area := 0.0
			for i in plan.shape.size():
				area += plan.shape[i].cross(plan.shape[(i + 1) % plan.shape.size()]) * 0.5
				assert_float(plan.shape[i].length()).is_less(290.0)
			assert_float(area).is_greater(PI * 290.0 * 290.0 * (0.55 if from == Vector2.ZERO else 0.3))
			for k: float in [0.0, 0.5, 1.0]:
				assert_float(GwLiftSlab.risen(0.01, k)).is_less(0.4)
				assert_float(GwLiftSlab.risen(GwLiftSlab.UP + GwLiftSlab.WAIT, k)).is_greater(0.89)
				assert_float(GwLiftSlab.risen(BrokenGround.FALL_AT, k)).is_greater(0.89)  # 판정의 판이 서 있는 동안 떠 있다
				assert_float(GwLiftSlab.risen(BrokenGround.DOWN_AT, k)).is_equal_approx(0.0, 0.001)


## 가장자리에 놓인 것은 두고 들리고, 한가운데 것 때문에 구멍이 나지는 않는다.
func test_the_lump_leaves_the_things_at_its_edge() -> void:
	var bare := 0
	for n in 6:
		var mark := n / 6.0 + 0.01
		var plan := _lifted(Vector2.ZERO, mark)
		assert_array(_lifted(Vector2.ZERO, mark, [Rect2(-10, 40, 20, 20)] as Array[Rect2]).shape).is_equal(plan.shape)
		assert_int(plan.shape.size()).is_between(5, 19)  # 칸을 따라 구불거리지 않는 큰 면들
		assert_bool(Geometry2D.is_point_in_polygon(Vector2(225, 70), plan.shape)).is_true()
		var kept := _lifted(Vector2.ZERO, mark, [Rect2(200, 45, 50, 50)] as Array[Rect2])
		assert_bool(Geometry2D.is_point_in_polygon(Vector2(225, 70), kept.shape)).is_false()
		assert_float(GwLiftSlab.area(kept.shape)).is_greater(GwLiftSlab.area(plan.shape) * 0.7)
	for n in 60:  # 무엇이 어디 놓여 있든 땅은 온전히 들리고, 그것을 피해 홈이 패이지 않는다 (홈은 외딴 검은 구덩이로 보였다)
		var at := Vector2.from_angle(n * 2.4) * (165.0 + n * 1.3)
		var mark := fposmod(n * 0.237, 1.0)
		var kept := _lifted(Vector2.ZERO, mark, [Rect2(at - Vector2(25, 25), Vector2(50, 50))] as Array[Rect2])
		assert_object(kept.mesh).override_failure_message("%d" % n).is_not_null()
		var whole := GwLiftSlab.area(_lifted(Vector2.ZERO, mark).shape)
		assert_float(GwLiftSlab.area(kept.shape)).override_failure_message("%d" % n).is_greater(whole * 0.69)
		bare += int(not Geometry2D.is_point_in_polygon(at, kept.shape))
	assert_int(bare).is_greater_equal(40)  # 거의 덮지 않는다


## 셰이더가 같은 수를 쓴다: 올라선 몸이 땅과 함께 오르내린다.
func test_the_slab_shader_knows_the_same_numbers() -> void:
	for bit: String in ["HIGH = %.1f;" % GwLiftSlab.HIGH, "LOW = %.2f;" % GwLiftSlab.LOW, "RISE = %.2f;" % GwLiftSlab.UP, "LATE = %.2f;" % GwLiftSlab.WAIT,
			"FALL_AT = %.2f;" % BrokenGround.FALL_AT, "DROP = %.2f;" % BrokenGround.DROP, "SEEP = %.2f;" % GwLiftSlab.FADE]:
		assert_bool(GwLiftSlab.SLAB.code.contains(bit)).override_failure_message(bit).is_true()


## 땅 위의 몸은 땅만큼 올려 그리고 (자리는 그대로), 떨어지면 내려놓는다. 땅 밖의 몸, 스스로 더 높이 뜬 몸은 그대로.
func test_bodies_ride_the_lump() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	assert_object(rb).is_not_null()
	var on := _foe(Vector2(60, 40), BOSS)
	var off := _foe(Vector2(320, 0), BOSS)
	var plan := _lifted(Vector2.ZERO, 0.2)
	var ride := GwSlabRide.new(ctx, plan, Vector2.ZERO)
	assert_float(GwSlabRide.mark_up(on)).is_greater(90.0)  # 들리는 그 틀에 맞은 자국도 땅 높이에
	assert_float(GwSlabRide.mark_up(off)).is_equal(0.0)
	ride.tick(0.2)
	assert_float(GwSlabRide.raised(on)).is_equal_approx(plan.height(on.global_position, 0.2), 0.01)
	assert_float(GwSlabRide.raised(on)).is_between(GwLiftSlab.HIGH * 0.6, GwLiftSlab.HIGH)
	assert_vector(on.global_position).is_equal(Vector2(60, 40))
	var fire: GhostFire = auto_free(GhostFire.new())
	add_child(fire)
	for e: Enemy in [on, off]:
		e.data = e.data.duplicate()
		e.data.ghost_color = Color.WHITE
		e.data.ghost_fire_scale = 1.0
	assert_int(fire.fires().size()).is_equal(1)  # 땅 밖의 몸만: 들린 몸의 혼불만 옛 자리에 남지 않는다
	assert_float(GwSlabRide.raised(off)).is_equal(0.0)
	assert_float(GwSlabRide.surface(on)).is_equal(GwSlabRide.raised(on))
	ride.tick(BrokenGround.DOWN_AT)
	assert_bool(on.has_meta(GwSlabRide.RAISED)).is_false()
	var bars: EnemyBars = auto_free(EnemyBars.new())
	assert_float(bars._feet(on).y).is_equal(on.global_position.y)
	ride.tick(0.2)
	assert_float(bars._feet(on).y).is_equal_approx(on.global_position.y - GwSlabRide.surface(on), 0.01)
	on.set_meta(EnemyNameTag.TAG_Y, -90.0)  # 막대 자리가 벌써 올려 그린 머리에서 왔다: 두 번 올리지 않는다
	assert_float(bars._feet(on).y).is_equal(on.global_position.y)
	on.remove_meta(EnemyNameTag.TAG_Y)
	ride.end()
	assert_bool(on.has_meta(GwSlabRide.RAISED)).is_false()


## 이 짝패의 땅에서만 뇌진격의 별 모양 금은 땅의 금에 자리를 내준다. 완성 변형의 그림은 떨어질 때까지 덩이 밑, 그 뒤엔 위. 혼자 쓴 뇌진격은 그대로.
func test_the_ground_cracks_instead_of_the_star() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"tap", runs)
	await _run(runs, 20)
	var alone := _art(QuakeEarthFx)[0] as QuakeEarthFx
	assert_bool(alone.lent).is_false()
	assert_that(alone.tone).is_equal(Color.WHITE)
	alone.free()
	_cast(rb, &"counter", runs)
	await _run(runs, 90)
	_cast(rb, &"tap", runs)
	while _art(QuakeEarthFx).is_empty():
		await _run(runs, 1)
	var quake := _art(QuakeEarthFx)[0] as QuakeEarthFx
	var slab := _art(GwLiftedGround)[0] as GwLiftedGround
	assert_bool(quake.lent).is_true()
	assert_that(quake.tone).is_equal(GwSlabRide.EARTH)
	assert_bool(quake.is_greater_than(slab)).is_false()
	slab._ride.tick(BrokenGround.DOWN_AT)
	assert_bool(quake.is_greater_than(slab)).is_true()
	var edge := GwLiftSlab.middle(slab._ride.plan.shape)
	for v in slab._ride.plan.shape:
		edge = v * 0.95 if v.y > edge.y else edge
	slab._ride.plan.from = edge  # 앞턱에서 쳤다: 제 금이 흙 단면 밑으로 비어져 나오지 않게 여기도 땅의 금으로
	slab._ride._quake = null
	slab._ride._take(quake)
	assert_bool(quake.lent).is_true()
	slab._ride.plan.from = edge * 1.3  # 들린 땅 밖에서 쳤다: 제 금을 그대로 둔다
	slab._ride._quake = null
	slab._ride._take(quake)
	assert_bool(quake.lent).is_false()
	var late: QuakeEarthFx = auto_free(QuakeEarthFx.new())
	GwSlabRide.meet(late)  # 떨어진 뒤의 것은 안 건드린다
	assert_that(late.tone).is_equal(Color.WHITE)


## 짝패가 든 땅은 뒤늦은 물결이 빼앗지 않고, 물결이 든 땅은 짝패가 넘겨받는다.
func test_the_pair_takes_the_ground_over() -> void:
	ctx = SkillContext.new()
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var ground := GwQuakeGround.stamp(ctx.fx, Vector2(40, 0), 290.0, 1.0, 2, true)
	var wave := GwLiftedGround.raise(ctx, ground, GwLiftPlan.new(290.0, 0.7, Rect2(), ground.mark))
	var lump := GwLiftSlab.new(290.0, ground.mark)
	lump.aim(Vector2.ZERO, BrokenGround.plan(270.0, Vector2.ZERO))
	var pair := GwLiftedGround.raise(ctx, ground, lump)
	assert_object(pair).is_not_null()
	assert_bool(wave.is_queued_for_deletion()).is_true()
	assert_object(GwLiftedGround.raise(ctx, ground, GwLiftPlan.new(290.0, 0.7, Rect2(), ground.mark))).is_null()
	assert_bool(pair.is_queued_for_deletion()).is_false()


## 짝이 있으면 어떤 정복자의 땅이든 되짚을 수 있는 칸으로 갈라진다 (들릴 조각이 그려진 금과 맞게). 구역을 넘으면 들린 조각도 걷힌다.
func test_the_pair_cracks_the_ground_it_can_lift() -> void:
	var rb := _build(GW, {&"pair_ground": 1})
	_layer()
	var runs := []
	_cast(rb, &"counter", runs)
	await _run(runs, 90)
	var ground := _art(GwQuakeGround)[0] as GwQuakeGround
	assert_float((ground.material as ShaderMaterial).get_shader_parameter("loose")).is_equal(1.0)
	var plan := SynergyBrokenGround.mark(player).plan as GwLiftSlab
	assert_float(plan._cells._seed).is_equal(ground.mark)
	assert_bool(plan.step()).is_false()  # 기다리는 동안 다 짰다
	assert_int(plan.pieces.size()).is_greater(12)
	_cast(rb, &"tap", runs)
	var pair := runs[-1] as SynergyBrokenGround.BreakRun
	while _art(GwLiftedGround).is_empty():
		await _run(runs, 1)
	assert_float(ground._stay).is_greater(0.0)
	assert_bool(pair.cancel()).is_true()
	assert_bool((_art(GwLiftedGround)[0] as Node).is_queued_for_deletion()).is_true()
