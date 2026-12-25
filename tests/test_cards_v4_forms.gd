extends CardsV4Rig
## 패 v4 광개토·사임당 큰 변형: 켜면 정말 달라진다 (실제로 쳐서 견준다).


# --- 큰 변형: 실제로 쳐서 견준다

func test_restamp_slams_the_same_spot_again() -> void:
	var rb := _build(GW)
	_foe(Vector2(90, 0))
	var once := await _use(rb, &"counter", 1.4)
	enemies.clear()
	rb = _build(GW, {&"major_restamp": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"counter", 1.4)).is_equal(once * 2)


func test_pillar_gathers_the_bolts_on_one_foe() -> void:
	var got := []
	for cards: Dictionary in [{}, {&"major_pillar": 1}]:
		enemies.clear()
		var rb := _build(GW, cards)
		var near := _foe(Vector2(90, 0))
		for i in 6:
			_foe(Vector2.from_angle(TAU * i / 6.0 + 0.4) * 330.0)
		var all := await _use(rb, &"charge", 3.6)
		got.append([int(near.get_meta(&"n")), all - int(near.get_meta(&"n"))])
	assert_int(got[1][0]).is_greater(got[0][0] + 5)  # 겨눈 적은 훨씬 많이
	assert_int(got[1][1]).is_less(got[0][1])  # 다른 적에게 가던 벼락은 줄어든다


## 긴 가둠: 풀릴 때까지 먹 테가 남고, 적이 안에 굳어 있다가 테와 함께 풀린다.
func test_long_hold_keeps_rim_and_foes_until_release() -> void:
	var rb := _build(SA, {&"major_long_hold": 1})
	assert_int((rb.hero.kit.charge as CanvasSkill).hold_rim).is_equal(1)
	var e := _foe(Vector2(120, 0), SOLDIER)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var rim := CanvasHold.start(ctx, Vector2.ZERO, 280.0, [e] as Array[Enemy], 1.0, Color.WHITE)
	e.stun(1.0)
	assert_bool(CanvasHold.stiff(e)).is_true()
	rim._process(0.9)
	assert_float(rim.alpha()).is_equal(1.0)
	rim._process(0.15)
	assert_bool(CanvasHold.stiff(e)).is_false()
	assert_float(rim.alpha()).is_less(1.0)
	var first := CanvasHold.start(ctx, Vector2.ZERO, 280.0, [e] as Array[Enemy], 0.5, Color.WHITE)
	var second := CanvasHold.start(ctx, Vector2.ZERO, 280.0, [e] as Array[Enemy], 2.0, Color.WHITE)
	first._process(0.6)
	assert_bool(CanvasHold.stiff(e)).is_true()  # 겹친 화폭: 먼저 것이 끝나도 굳은 채
	second._process(2.1)
	assert_bool(CanvasHold.stiff(e)).is_false()


func test_petals_bounce_to_neighbours_and_back_on_a_lone_foe() -> void:
	var rb := _build(SA)
	_foe(Vector2(90, 0))
	var bare := await _use(rb, &"counter", 1.2)
	enemies.clear()
	rb = _build(SA, {&"major_petal_hop": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"counter", 1.2)).is_equal(bare + 2)  # 혼자면 되돌아와 친다 (헛패 아님)
	enemies.clear()
	rb = _build(SA, {&"major_petal_hop": 1})
	_foe(Vector2(200, 0))
	var out := _foe(Vector2(340, 0))  # 매화 밖, 맞은 적 옆
	await _use(rb, &"counter", 1.2)
	assert_int(int(out.get_meta(&"n"))).is_equal(1)


func test_petals_are_capped_in_a_crowd() -> void:
	_build(SA)
	for i in 30:
		_foe(Vector2.from_angle(TAU * i / 30.0) * 120.0)
	ctx.skill = SA.kit.counter
	assert_int(PetalHop.throw(ctx, enemies, 2, 5)).is_equal(PetalHop.MAX_PETALS)


func test_long_hold_traps_one_second_more_at_any_charge() -> void:
	var a := _build(SA).hero.kit.charge as CanvasSkill
	var b := _build(SA, {&"major_long_hold": 1}).hero.kit.charge as CanvasSkill
	for c: float in [0.0, 0.5, 1.0]:
		assert_float(b.hold_for(c) - a.hold_for(c)).is_equal_approx(1.0, 0.001)


## 겹화폭: 큰 화폭 밖 옆 무리에 작은 화폭이 하나 더. 옆이 비었으면 같은 자리에 겹쳐 헛패가 아니다.
func test_twin_canvas_opens_on_the_crowd_beside() -> void:
	var rb := _build(SA)
	_foe(Vector2(60, 0), SOLDIER)
	var bare := await _use(rb, &"charge", 2.4)
	enemies.clear()
	rb = _build(SA, {&"major_twin": 1})
	_foe(Vector2(60, 0), SOLDIER)
	assert_int(await _use(rb, &"charge", 2.4)).is_greater(bare)  # 혼자뿐이면 겹친다
	enemies.clear()
	rb = _build(SA, {&"major_twin": 1})
	_foe(Vector2(60, 0), SOLDIER)
	var beside := _foe(Vector2(0, -400), SOLDIER)
	_foe(Vector2(60, -400), SOLDIER)
	_foe(Vector2(0, 420), SOLDIER)
	for i in 4:
		_foe(Vector2(440, 30 * i), SOLDIER)  # 화면 옆 밖: 더 많아도 안 고른다
	var s := rb.hero.kit.charge as CanvasSkill
	assert_vector(s.twin_spot(ctx, Vector2.ZERO, 300.0, 180.0)).is_equal_approx(beside.global_position + Vector2(30, 0), Vector2.ONE * 0.1)
	assert_float(s.small_one(1.0).max_radius).is_equal_approx(s.radius_for(1.0) * 0.6, 0.01)
	await _use(rb, &"charge", 2.4)
	assert_int(int(beside.get_meta(&"n"))).is_greater(0)
	assert_int(int(enemies[3].get_meta(&"n"))).is_equal(0)  # 하나만, 더 많이 모인 쪽


func test_one_target_puts_every_critter_on_one_foe() -> void:
	for on: bool in [false, true]:
		enemies.clear()
		var rb := _build(SA, {&"major_focus": 1} if on else {})
		for i in 4:
			_foe(Vector2(70 + 40 * i, 60 * (i % 2)), SOLDIER)  # 졸병: 센 적은 이 패 없이도 모인다
		var s := rb.hero.kit.tap as CritterSkill
		ctx.skill = s
		var picked := {}
		var made: Array = []
		for i in 4:
			var c := s.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, s.bites)
			add_child(c)
			c.set_physics_process(false)
			c.global_position = Vector2(60 * i, 30)
			made.append(c)
			picked[c.pick_target()] = true
		assert_int(picked.size()).override_failure_message("한 놈 물기 %s" % on).is_equal(1 if on else 4)
		assert_int(s.bites).is_equal((SA.kit.tap as CritterSkill).bites + (2 if on else 0))
		for c: Node in made:
			c.free()


func test_one_target_moves_on_when_it_falls() -> void:
	_build(SA)
	var a := _foe(Vector2(50, 0))
	var b := _foe(Vector2(90, 0))
	assert_object(CritterPile.one_target(player, a)).is_same(a)
	assert_object(CritterPile.one_target(player, b)).is_same(a)
	a.health.current = 0
	assert_object(CritterPile.one_target(player, b)).is_same(b)


## 넓은 벼락: 장마다 벼락 가지가 맞는 끝까지 더 뻗고, 맞는 폭(적 몸 끝) 밖으로는 안 나간다. 0장은 예전 그대로.
func test_wide_dash_bolts_spread_with_the_hit_width() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	var bare := float(g.scaled_def(_build(GW).hero.kit.dash as SkillDef).get("width"))
	assert_float(GwStorm.side_k(&"run", 0, 300.0, bare)).is_equal(1.0)
	var was := 0.0
	for k in [1, 2, 3]:
		var w := float(g.scaled_def(_build(GW, {&"trail_wide": k}).hero.kit.dash as SkillDef).get("width"))
		for kind: StringName in [&"run", &"trail"]:  # 벼락도 갈라진 땅도, 가장 짧은 길(200px)에서도
			for i in int(GwStormMesh.SETS[kind]):
				var reach := GwStorm.side_k(kind, i, 200.0, w) * GwStormMesh.half(kind, i) * 200.0
				assert_float(reach).override_failure_message("%s %d 폭 %.0f 닿음 %.0f" % [kind, i, w, reach]).is_between(w * 0.45, w * 0.5 + 20.0)
		assert_float(w).is_greater(was + 5.0)
		was = w


## 많은 진동·여진: 는 타마다 갈라짐이 한 벌 더 (0장은 예전 그대로 하나), 여진에는 돌이 솟는다 (31).
func test_quake_draws_each_added_beat_and_the_aftershock() -> void:
	var made := {}
	for cards: Dictionary in [{}, {&"quake_heavy": 2}]:
		var rb := _build(GW, cards)
		_foe(Vector2(90, 0))
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var seen := {}
		var on_add := func(n: Node) -> void:
			if n is QuakeEarthFx:
				seen[n.get_instance_id()] = true
		get_tree().node_added.connect(on_add)
		await _use(rb, &"tap", 1.2)
		get_tree().node_added.disconnect(on_add)
		made[cards.size()] = seen.size()
		enemies.clear()
	assert_int(made[1] - made[0]).is_equal(2)


## 뇌진격 여진·정복자 되찍기에는 돌이 솟고, 0장에는 없다. 돌 하나 자리에는 제 벌만 그려진다 (여섯 벌이 겹쳐 뭉쳤다, 31).
func test_second_strikes_throw_stones() -> void:
	for row: Array in [[{}, &"tap", 0], [{&"major_aftershock": 1}, &"tap", 12], [{}, &"counter", 0], [{&"major_restamp": 1}, &"counter", 14]]:
		var rb := _build(GW, row[0])
		_foe(Vector2(90, 0))
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var most := 0
		var run := (rb.hero.kit.get(row[1]) as SkillDef)
		ctx.skill = run
		var r := run.cast(ctx, 1.0)
		for i in 90:
			await get_tree().physics_frame
			if r and not r.finished:
				r.tick(1.0 / 60.0)
			var storm := ctx.fx.get_node_or_null(NodePath(GwStorm.NAME)) as GwStorm
			most = maxi(most, storm._rocks.live() if storm else 0)
		assert_int(most).override_failure_message("%s %s 돌 %d" % [row[0], row[1], most]).is_equal(row[2])
		enemies.clear()
	var u: PackedVector2Array = GwStormMesh.of(&"rock").surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var sets := {}
	for v in u:
		sets[floorf((v.x + 2.0) / 4.0)] = true
	assert_int(sets.size()).is_equal(int(GwStormMesh.SETS[&"rock"]))


## 화접도: 두 번째 입에 물린 적에게서 나비 둘이 옆 적으로 번진다 (갈라진 나비는 또 갈라지지 않는다).
func test_butterflies_spill_to_the_next_foe() -> void:
	var rb := _build(SA, {&"major_butterflies": 1})
	for i in 6:
		_foe(Vector2(70 + 130 * (i % 3), -80 + 160 * int(i / 3)), SOLDIER)
	var s := rb.hero.kit.tap as CritterSkill
	assert_int(s.spill).is_equal(2)
	assert_int(s.extra_butterflies).is_equal(0)
	var n := await _use(rb, &"tap", 5.0)
	assert_int(n).is_greater_equal(s.count * s.bites + s.count * s.spill * s.spill_bites)  # 둘 × 네 입 + 넷 × 세 입 (물기 둘레 튐은 그 위에)
	assert_int(get_tree().get_nodes_in_group(CritterSkill.GROUP).size()).is_equal(0)  # 끝없이 번지지 않는다
	assert_int(enemies.filter(func(e: Enemy) -> bool: return int(e.get_meta(&"n")) > 0).size()).is_greater_equal(4)  # 패 없이는 둘만 물린다


## 대장은 벌레를 0.25초 만에 털어 낸다: 화접도는 대장에게는 첫 입에 갈라지고, 갈라진 나비의 한 입은 줄지 않는다 (30).
func test_butterflies_spill_from_a_boss_at_the_first_bite() -> void:
	var got := []
	for cards: Dictionary in [{}, {&"major_butterflies": 1}]:
		enemies.clear()
		var rb := _build(SA, cards)
		var boss := _foe(Vector2(130, 0), BOSS)
		await _use(rb, &"tap", 0.7)
		got.append(int(boss.get_meta(&"raw")))
		for n in get_tree().get_nodes_in_group(CritterSkill.GROUP):
			n.free()
		boss.free()
	assert_int(got[1]).override_failure_message("대장 첫 0.7초 %s" % [got]).is_greater(got[0] + 5)


## 정복자의 땅 (GwQuakeGround): 진짜로 쳐서, 맞는 끝까지의 땅 하나가 쿵마다 넓어진다. 되찍기는 남은 땅이 다시 울리거나 같은 자리에 새로 갈라진다. 다 살면 사라진다.
func test_conqueror_ground_reaches_the_hit_edge_and_leaves() -> void:
	for cards: Dictionary in [{}, {&"conq_power": 1}, {&"major_restamp": 1}, {&"conq_wide": 3}]:
		enemies.clear()
		var rb := _build(GW, cards)
		var c := rb.hero.kit.counter as ConquerorSkill
		_foe(Vector2(90, 0))
		var fx: FxLayer = auto_free(FxLayer.new())
		ctx.fx = fx
		add_child(fx)
		await _use(rb, &"counter", 0.45)
		var found := fx.find_children("*", "GwQuakeGround", true, false)
		assert_int(found.size()).override_failure_message(str(cards)).is_equal(1)
		var g := found[0] as GwQuakeGround
		assert_float(g.reach).is_equal_approx(c.radius + c.ring_edge_px, 0.1)
		assert_float(g._to).is_equal(1.0)
		for i in 60 * 2:
			if is_instance_valid(g) and not g.is_queued_for_deletion():
				g._process(1.0 / 60.0)
		assert_bool(not is_instance_valid(g) or g.is_queued_for_deletion()).is_true()


## 쿵마다 같은 땅이 더 멀리 벌어진다.
func test_quake_ground_beats_widen() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var last := 0.0
	var first: GwQuakeGround = null
	for k: float in [0.0, 0.5, 1.0]:
		var g := GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, k, 2)
		first = g if first == null else first
		assert_object(g).is_same(first)
		g._process(0.1)
		assert_float(g.front).is_greater(last)
		last = g.front
	assert_float(last).is_equal(1.0)
	first._process(0.4)
	var born := first._born
	GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 0.0, 2)  # 되찍기: 같은 땅이 다시 울려도 흙덩이는 사라졌다 나오지 않는다
	assert_vector(first._born).is_equal(born)
	assert_float(first._ages.x).is_equal(0.0)
	assert_float(first.front).is_equal(1.0)
	var one := GwQuakeGround.stamp(fx, Vector2(900, 0), 270.0, 1.0, 0)  # 한 번에 치면 (타가 하나) 모든 흙덩이가 그때
	assert_vector(one._born).is_equal(Vector3.ZERO)
	assert_object(GwQuakeGround.stamp(null, Vector2.ZERO, 270.0, 0.0, 0)).is_null()
