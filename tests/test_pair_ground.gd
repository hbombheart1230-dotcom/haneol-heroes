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
	assert_int(_art(GwGroundBurst).size()).is_equal(1)  # 부른 땅에 그림이 있다
	assert_dict(SynergyBrokenGround.mark(player)).is_empty()
	await _run(runs, 90)
	assert_int(_art(GwGroundBurst).size()).is_equal(0)
	_cast(rb, &"tap", runs)
	await _run(runs, 20)
	assert_int(_art(GwGroundBurst).size()).is_equal(0)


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


## 뒤의 두 판 사이 틈: 자로 그은 줄이 아니라 좌우로 꺾인다. 맞닿은 두 변만 같은 값으로 꺾이고, 판의 그물은 접히지 않는다.
func test_the_seam_bends_and_stays_shut() -> void:
	var rng := RandomNumberGenerator.new()
	for k in 24:
		var plates := BrokenGround.plan(270.0, Vector2.from_angle(k * 0.7) * 60.0 * (k % 4))
		rng.seed = k
		var phase := rng.randf() * TAU
		var bent := BrokenGroundFx.seams(plates)
		var shared := {}  # 꺾이는 변의 값 → 그 변을 가진 판 수
		for i in plates.size():
			for s: Vector3 in bent[i]:
				if s.x > 0.0:
					shared[s] = int(shared.get(s, 0)) + 1
			var shape := BrokenGroundFx._ragged(plates[i].shape, plates[i].at, rng, bent[i], phase)
			for q in shape.size():  # 가운데서 펼친 조각이 뒤집히지 않는다
				var area := (shape[q] - plates[i].at).cross(shape[(q + 1) % shape.size()] - plates[i].at) * 0.5
				assert_float(area).override_failure_message("%d %d %f" % [k, i, area]).is_greater(-50.0)
		assert_int(shared.size()).is_greater(0)
		for s: Vector3 in shared:
			assert_int(int(shared[s])).is_equal(2)
			var xs := range(int(s.y), int(s.z), 4).map(func(y: int) -> float: return BrokenGroundFx.bend(y, s, phase))
			assert_float(float(xs.max()) - float(xs.min())).is_greater(s.x * 0.5)
			assert_float(BrokenGroundFx.bend(s.y, s, phase)).is_equal_approx(0.0, 0.01)


## 그 꺾임이 그려지는 그물까지 간다: 맞닿은 변의 점들이 곧은 줄에서 벗어난 폭 (이빨만이면 5px 안쪽).
func test_the_drawn_seam_is_not_a_ruler_line() -> void:
	var plates := BrokenGround.plan(270.0, Vector2.ZERO)
	var bent := BrokenGroundFx.seams(plates)
	for k in 8:
		var arr := BrokenGroundFx.mesh(plates).surface_get_arrays(0)
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var more: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		var seen := 0
		for n in plates.size():
			var shape := plates[n].shape
			for e in shape.size():
				var s: Vector3 = bent[n][e]
				if s.x <= 0.0:
					continue
				seen += 1
				var u := shape[e].direction_to(shape[(e + 1) % shape.size()])
				var off := []
				for i in uvs.size():  # 윗면(COLOR.b 1)에서 이 판(CUSTOM0.y)의 점만
					var d := u.cross(uvs[i] - shape[e])
					if cols[i].b > 0.75 and roundi(more[i * 2 + 1]) == n and uvs[i].y > s.y + 15.0 and uvs[i].y < s.z - 15.0 and absf(d) < 25.0:
						off.append(d)
				assert_int(off.size()).is_greater(3)
				assert_float(float(off.max()) - float(off.min())).override_failure_message(str(off)).is_greater(6.0)
		assert_int(seen).is_equal(2)


## 번지는 땅의 칸은 바닥에 그린 금을 따라 뜯기니 꺾지 않는다.
func test_the_spreading_ground_does_not_bend() -> void:
	var plates := BrokenGround.plan(270.0, Vector2.ZERO)
	for p in plates:
		p.crumbs = 3
	for one: Array in BrokenGroundFx.seams(plates):
		assert_bool(one.all(func(s: Vector3) -> bool: return s == Vector3.ZERO)).is_true()


## 터지는 흙 (37): 셀 수 있을 만큼 (판마다 둘, 모두 열), 그 판이 때리는 때에. 뿌리는 모두 맞는 땅 안 (갈라진 땅 안이고 친 자리에서 REACH 안). 낮고, 마지막 박자의 두 판에서 하나씩만 높다.
func test_the_burst_stays_on_the_ground_that_hits() -> void:
	for from: Vector2 in [Vector2.ZERO, Vector2(-130, 50), Vector2(0, 260)]:
		for run in 20:
			var plates := BrokenGround.plan(270.0, from)
			var got := GwGroundBurst.field_strokes(270.0, from, plates, run)
			assert_int(got.size()).is_equal(10)
			var tall := got.filter(func(s: GwGroundBurst.Stroke) -> bool: return s.high > 185.0)
			assert_int(tall.size()).is_equal(2)
			assert_object(BrokenGround.owner(plates, tall[0].root)).is_not_same(BrokenGround.owner(plates, tall[1].root))
			for s: GwGroundBurst.Stroke in tall:
				assert_bool(BrokenGround.owner(plates, s.root).last).is_true()
				assert_float(s.high).is_less(GwGroundBurst.HIGH)
			for s in got:
				assert_float(s.root.length()).is_less(270.0)
				assert_float(s.root.distance_to(from)).is_less(BrokenGround.REACH)
				assert_float(s.when).is_equal(BrokenGround.owner(plates, s.root).when)
	assert_array(GwGroundBurst.field_strokes(270.0, Vector2(590, 0), BrokenGround.plan(270.0, Vector2(590, 0)), 1)).is_empty()


## 획의 뿌리는 땅에 그려진 바로 그 금에 놓인다: 두 셰이더의 칸 셈이 같다.
func test_the_burst_reads_the_same_cells() -> void:
	var ground := GwQuakeGround.SHADER.code
	var burst := GwGroundBurst.SHADER.code
	for bit: String in ["vec3(0.1031, 0.103, 0.0973)", "a.yzx + 33.33", "seed * vec2(37.7, 17.3)", "0.25 + 0.5 * abs(fract((a.xx + a.yz) * a.zy) * 2.0 - 1.0) + vec2(shift(c.y), 0.0)", "0.12 + 0.76 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453)", "0.5 * mod(row, 2.0)", "seed * 19.0", "cell = 86.0"]:
		assert_bool(ground.contains(bit) and burst.contains(bit)).override_failure_message(bit).is_true()
