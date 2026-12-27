extends CardsV4Rig
## 패 v4 광개토·사임당 큰 변형: 켜면 정말 달라진다 (실제로 쳐서 견준다).


# --- 큰 변형: 실제로 쳐서 견준다

## 정복자 완성: 또 내리찍지 않고 깨진 땅이 이어 솟아 저마다 한 번 더 맞는다 (자세히는 test_conqueror_once).
func test_conqueror_heave_hits_once_more() -> void:
	var rb := _build(GW)
	_foe(Vector2(90, 0))
	var once := await _use(rb, &"counter", 1.4)
	enemies.clear()
	rb = _build(GW, {&"major_restamp": 1})
	_foe(Vector2(90, 0))
	assert_int(await _use(rb, &"counter", 1.4)).is_equal(once + 1)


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


## 겹화폭: 큰 화폭 밖에 따로 모인 무리에 작은 화폭이 하나 더. 따로 모인 무리가 없으면 둘째 고리 없이 그 피해가 큰 화폭의 타에 든다.
func test_twin_canvas_opens_only_on_a_crowd_apart() -> void:
	var got := []
	for cards: Dictionary in [{}, {&"major_twin": 1}]:
		enemies.clear()
		var alone := _build(SA, cards)
		var e := _foe(Vector2(60, 0))  # 밀려나 먹 자국을 벗어나지 않는 무거운 적
		var hp := e.health.current
		var n := await _use(alone, &"charge", 4.2)  # 먹 자국(3초)이 다 마를 때까지: 다음 판의 적을 치지 않게
		got.append([n, hp - e.health.current])
	assert_int(got[1][0]).is_equal(got[0][0])  # 타 수는 그대로, 한 타가 세다
	assert_int(got[1][1]).is_greater(got[0][1])
	enemies.clear()
	var rb := _build(SA, {&"major_twin": 1})
	_foe(Vector2(60, 0), SOLDIER)
	var beside := _foe(Vector2(0, -400), SOLDIER)
	_foe(Vector2(60, -400), SOLDIER)
	var s := rb.hero.kit.charge as CanvasSkill
	assert_bool(s.twin_spot(ctx, Vector2.ZERO, 300.0, 180.0).is_finite()).is_false()  # 둘은 무리가 아니다
	_foe(Vector2(30, -400), SOLDIER)
	_foe(Vector2(0, 420), SOLDIER)
	for i in 4:
		_foe(Vector2(440, 30 * i), SOLDIER)  # 화면 옆 밖: 더 많아도 안 고른다
	assert_vector(s.twin_spot(ctx, Vector2.ZERO, 300.0, 180.0)).is_equal_approx(beside.global_position + Vector2(30, 0), Vector2.ONE * 0.1)
	assert_float(s.small_one(1.0).max_radius).is_equal_approx(s.radius_for(1.0) * 0.6, 0.01)
	await _use(rb, &"charge", 2.4)
	assert_int(int(beside.get_meta(&"n"))).is_greater(0)
	assert_int(int(enemies[4].get_meta(&"n"))).is_equal(0)  # 하나만, 더 많이 모인 쪽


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
		assert_int(s.bites).is_equal((SA.kit.tap as CritterSkill).bites)  # 32: 두 입 더 대신 물결 (CritterForms)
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


## 넓은 벼락: 길 폭 97 → 110 · 125 · 142 (넷째 장 160). 0장의 그 벼락이 장마다 굵어지고 넓어지며 옆가지가 하나씩 는다 (메인 12-27: 첫 장에서 가는 줄기로 바뀌어 약해 보였다).
func test_wide_dash_bolts_thicken_with_the_hit_width() -> void:
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	var g := SkillGrowthData.get_default()
	var bare := float(g.scaled_def(_build(GW).hero.kit.dash as SkillDef).get("width"))
	assert_float(GwStroke.run_w(bare)).is_equal(4.0)
	var was := 4.0
	var wide := [0, 1, 2].map(func(i: int) -> float: return GwStroke.reach(i, 200.0, bare))
	assert_float(GwStroke.kind(bare, 0)).is_equal(4.0)
	for k in [1, 2, 3]:
		var w := float(g.scaled_def(_build(GW, {&"trail_wide": k}).hero.kit.dash as SkillDef).get("width"))
		var thick := GwStroke.run_w(w)
		assert_float(w).is_equal_approx([110.0, 125.0, 142.0][k - 1], 0.6)
		assert_float(thick).is_greater(was)
		assert_float(GwStroke.beat_w(w)).is_greater(2.0)  # 0장에 거듭 치는 타의 굵기
		assert_float(GwStroke.kind(w, 0)).is_equal_approx(4.0 + 0.1 * k, 0.001)
		for i in GwStormMesh.RUNS:  # 내닫기 길 (200px)
			var far := GwStroke.reach(i, 200.0, w)
			assert_float(far).is_greater(wide[i])
			assert_float(far - 21.0 * thick * 0.25).is_less_equal(maxf(w * 0.5 + 8.0, wide[i]) + 0.1)
			wide[i] = far
		was = thick


## 정복자 완성은 땅이 이어 솟을 때 낮은 흙먼지만 낸다 (똑같은 갈색 돌이 적을 덮어 뺐다, 12-26). 0장에는 없다.
func test_second_strikes_raise_low_dust() -> void:
	for row: Array in [[{}, 0], [{&"major_restamp": 1}, GroundDust.MOST]]:
		var rb := _build(GW, row[0])
		_foe(Vector2(90, 0))
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var most := 0
		var skill := rb.hero.kit.counter as SkillDef
		ctx.skill = skill
		var r := skill.cast(ctx, 1.0)
		for i in 90:
			await get_tree().physics_frame
			if r and not r.finished:
				r.tick(1.0 / 60.0)
			var heave := r as ConquerorSkill.HeaveRun
			if heave and is_instance_valid(heave._dust):
				most = maxi(most, heave._dust.made)
		assert_int(most).override_failure_message("%s 흙먼지 %d" % [row[0], most]).is_equal(row[1])
		enemies.clear()


## 화접도: 두 번째 입에 물린 적에게서 나비 둘이 옆 적으로 번진다 (갈라진 나비는 또 갈라지지 않는다).
func test_butterflies_spill_to_the_next_foe() -> void:
	var rb := _build(SA, {&"major_butterflies": 1})
	for i in 6:
		_foe(Vector2(70 + 130 * (i % 3), -80 + 160 * int(i / 3)), SOLDIER)
	var s := rb.hero.kit.tap as CritterSkill
	assert_int(s.spill).is_equal(2)
	assert_int(s.extra_butterflies).is_equal(0)
	var n := await _use(rb, &"tap", 7.0)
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


## 정복자의 땅 (GwQuakeGround): 진짜로 쳐서, 맞는 끝까지의 땅 하나가 쿵마다 넓어진다. 완성은 그 땅이 이어 솟는다. 다 살면 사라진다.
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
	GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 0.0, 2)  # 되찍기: 같은 땅이 다시 울린다
	assert_float(first._ages.x).is_equal(0.0)
	assert_float(first.front).is_equal(1.0)
	assert_object(GwQuakeGround.stamp(null, Vector2.ZERO, 270.0, 0.0, 0)).is_null()
