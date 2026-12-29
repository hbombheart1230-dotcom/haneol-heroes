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
	_cast(rb, &"tap", runs)
	await _run(runs, 20)
	assert_int(_art(GwLiftedGround).size()).is_equal(1)  # 부른 땅에 그림이 있다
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


func _lifted(from: Vector2, mark: float) -> GwLiftPair:
	var p := GwLiftPair.new(290.0, BrokenGround.WAVE, Rect2(), mark)
	while p.look():
		pass
	p.aim(from, BrokenGround.plan(270.0, from))
	while p.weave():
		pass
	return p


## 금 조각마다 (37): 제 자리를 맡은 판정의 판이 때리는 때에 들리고, 맞는 동안 떠 있고, 다섯 판이 꽂히는 때에 앉는다. 친 자리에서 닿지 않는 땅은 안 들린다. 바깥이 높다.
func test_pieces_lift_with_the_plate_that_hits() -> void:
	for from: Vector2 in [Vector2.ZERO, Vector2(-130, 50), Vector2(0, 260)]:
		for n in 6:
			var plan := _lifted(from, n / 6.0 + 0.01)
			assert_int(plan.pieces.size()).is_greater(12)
			for p in plan.pieces:
				var plate := BrokenGround.owner(plan.plates, p.at)
				assert_float(p.when).is_between(plate.when, plate.when + GwLiftPair.RIPPLE)
				assert_float(p.fall).is_greater(p.when + GwLiftPlan.RISE)
				assert_float(p.fall + GwLiftPlan.DROP).is_between(BrokenGround.DOWN_AT - 0.06, BrokenGround.DOWN_AT + 0.02)
				assert_float(p.high).is_between(30.0, GwLiftPlan.TOP)
				assert_bool(plan._stays(p)).is_equal(p.at.distance_to(from) < BrokenGround.REACH)


## 뛰어오른 동안 조금 걸었으면 박자가 바뀐 조각만 다시 짠다 (내려찍는 틀에 셈이 몰리지 않게). 때는 처음부터 그 자리로 짠 것과 두 틀 안에서 같다. 멀리 옮겼으면 모두 다시.
func test_a_late_step_is_followed() -> void:
	for step: Array in [[Vector2(-75, 32), 0.45], [Vector2(40, 170), 1.0]]:
		var plan := _lifted(Vector2(-60, 0), 0.31)
		plan.aim(step[0], BrokenGround.plan(270.0, step[0]))
		assert_float(float(plan._order.size()) / plan.pieces.size()).is_less_equal(step[1])
		while plan.weave():
			pass
		plan.bake()
		var right := _lifted(step[0], 0.31)
		right.bake()
		for i in plan.pieces.size():
			assert_int(plan.pieces[i].beat).is_equal(right.pieces[i].beat)
			assert_float(plan.pieces[i].when).is_equal_approx(right.pieces[i].when, GwLiftPair.RIPPLE)
		assert_int(_faces(plan)).is_equal(_faces(right))


func _faces(p: GwLiftPlan) -> int:
	return (p.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()


## 옥새가 아직 찍혀 있으면 그 밑은 안 들린다.
func test_the_sealed_ground_stays_under_the_pair() -> void:
	var open := _lifted(Vector2.ZERO, 0.2)
	var shut := _lifted(Vector2.ZERO, 0.2)
	open.bake()
	shut.hole = Rect2(-90, -90, 180, 180)
	shut.bake()
	assert_int(_faces(shut)).is_less(_faces(open))


## 짝패가 든 땅은 뒤늦은 물결이 빼앗지 않고, 물결이 든 땅은 짝패가 넘겨받는다.
func test_the_pair_takes_the_ground_over() -> void:
	ctx = SkillContext.new()
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var ground := GwQuakeGround.stamp(ctx.fx, Vector2(40, 0), 290.0, 1.0, 2, true)
	var wave := GwLiftedGround.raise(ctx, ground, GwLiftPlan.new(290.0, 0.7, Rect2(), ground.mark))
	var pair := GwLiftedGround.raise(ctx, ground, _lifted(Vector2.ZERO, ground.mark))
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
	var plan := SynergyBrokenGround.mark(player).plan as GwLiftPair
	assert_float(plan._cells._seed).is_equal(ground.mark)
	assert_bool(plan.look()).is_false()  # 기다리는 동안 다 봤다
	assert_int(plan.pieces.size()).is_greater(12)
	_cast(rb, &"tap", runs)
	var pair := runs[-1] as SynergyBrokenGround.BreakRun
	while _art(GwLiftedGround).is_empty():
		await _run(runs, 1)
	assert_float(ground._stay).is_greater(0.0)
	assert_bool(pair.cancel()).is_true()
	assert_bool((_art(GwLiftedGround)[0] as Node).is_queued_for_deletion()).is_true()
