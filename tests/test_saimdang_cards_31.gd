extends GdUnitTestSuite
## 사임당 패 그림 (31): 화폭 넓게 = 매화 가지, 풀벌레 = 모인 벌레가 둘레를 돎, 발묵 거듭 번짐 = 앞 먹을 걷는다. 그림만 바뀌고 0장은 그대로.

const SA := preload("res://data/heroes/shin_saimdang.tres")


func _ctx() -> SkillContext:
	var p := Player.new()
	p.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	c.fx = fx
	return c


func test_canvas_grows_two_branches_per_wide_card() -> void:
	var c := _ctx()
	assert_object(CanvasBranches.start(c, Vector2.ZERO, 300.0, 0.8, 0)).is_null()
	for cards in [1, 4]:
		var n: CanvasBranches = auto_free(CanvasBranches.start(c, Vector2.ZERO, 300.0, 0.8, cards))
		assert_int(n.count).is_equal(cards * 2)
		n._t = 0.6
		assert_float(n.bloom(n.count - 1).y).is_equal_approx(1.0, 0.01)
		n._t = 0.8 + CanvasBranches.DRY
		assert_float(n.bloom(0).y).is_equal_approx(0.0, 0.01)


func test_worm_cards_never_make_the_worm_bigger_than_a_body() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	var bare: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	s.long_cards = 3
	s.critter_size *= 1.5
	var fed: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	assert_float(bare.perch).is_equal(0.0)
	assert_float(bare.arc).is_equal(0.0)
	assert_float(fed.art_size).is_less_equal(s.art_max)
	assert_float(fed.arc).is_greater(0.0)
	assert_float(fed.touch_radius).is_equal(bare.touch_radius)


## 한 적에 모인 벌레는 둘레를 겹치지 않게 돈다 (메인 12-25 "보라 덩어리").
func test_gathered_worms_circle_without_overlap() -> void:
	for n in [2, 5, 9, 14]:
		var at := PackedVector2Array()
		for i in n:
			var s := CritterOrbit.place(i, n, 80.0, 78.0, 1.7)
			assert_float(s.x).is_greater_equal(80.0)
			at.append(CritterOrbit.offset(s))
		for i in n:
			for j in i:
				assert_float(at[i].distance_to(at[j])).is_greater(78.0 * 0.8)


func test_rebloom_clears_the_ink_before_it_but_keeps_the_hit() -> void:
	var c := _ctx()
	var ink := c.player.hero.kit.dash as InkBleedSkill
	ink.rebloom = 1
	var old: DamageZone = auto_free(DamageZone.new())
	old.damage = 3
	add_child(old)
	var wet: Array[DamageZone] = [old]
	ink.rebloom_waves(c, Vector2.ZERO, Vector2(240, 0), 2, wet)
	for i in 60:
		await get_tree().physics_frame
	assert_bool(old.no_art).is_true()
	assert_int(old.damage).is_equal(3)
	assert_int(wet.size()).is_equal(3)
	for z in wet:
		assert_bool(z.no_art).is_false()
	for z in wet:
		z.free()


## 가지는 적·영웅 아래 층, 빨리 마르는 먹도 치는 동안은 보인다 (독립 검토 12-25).
func test_branches_sit_under_enemies_and_ink_stays_visible_while_it_hits() -> void:
	var n: CanvasBranches = auto_free(CanvasBranches.new())
	assert_bool(SkillArtLayer.lowers(n)).is_true()
	var z: DamageZone = auto_free(DamageZone.new())
	assert_float(z.art_shade(0.5)).is_equal_approx(0.4, 0.001)  # 패가 없으면 예전 그대로
	z.art_alpha = 0.7
	z.art_dry = 2.2
	assert_float(z.art_shade(0.2)).is_greater_equal(DamageZone.ART_FLOOR - 0.001)
	assert_float(z.art_shade(0.0)).is_equal_approx(0.0, 0.001)


## 진짜 벌레 셋이 한 적을 노리면 저마다 다른 자리를 받고, 혼자거나 패가 없으면 (perch 0) 받지 않는다.
func test_worms_on_one_foe_get_their_own_seats() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	s.long_cards = 2
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/heavy.tres")
	add_child(foe)
	foe.set_physics_process(false)
	var worms: Array[SummonCritter] = []
	for i in 3:
		var w: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
		add_child(w)
		w.set_physics_process(false)
		w.add_to_group(CritterSkill.GROUP)
		w.target = foe
		worms.append(w)
	CritterOrbit._at = -1
	var seen := {}
	for w in worms:
		var seat := CritterOrbit.seat(w)
		assert_float(seat.x).is_greater(foe.body_radius)
		seen[CritterOrbit.offset(seat).round()] = true
	assert_int(seen.size()).is_equal(3)
	worms[1].perch = 0.0
	worms[2].target = null
	CritterOrbit._at = -1
	for w in worms:
		assert_float(CritterOrbit.seat(w).x).is_equal(0.0)
	CritterOrbit._at = -1


## 많이 패 = 화면의 벌레 수: 벌레가 몇이든 한 장에 작은 나비 둘씩. 0장은 없고, 늘어난 입을 다 쓰면 사라진다. 무는 수는 그대로.
func test_many_cards_bring_small_butterflies_without_extra_bites() -> void:
	for worms in [2, 4, 5, 6]:
		for cards in 5:
			var sum := 0
			for i in worms:
				sum += CritterOrbit.kin_for(cards, worms, i)
			assert_int(sum).is_equal(cards * CritterOrbit.KIN_PER_CARD)
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	for cards in [0, 4]:
		s.long_cards = cards
		s.cast(c, 0.0)
		var worms := get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(w: Node) -> bool: return not w.is_queued_for_deletion())
		assert_int(worms.size()).is_equal(s.count)
		var kin := 0
		for w: SummonCritter in worms:
			assert_int(w.bites).is_equal(s.bites)
			kin += CritterOrbit.kin_left(w)
			w.hits = cards * s.long_bites
			assert_int(CritterOrbit.kin_left(w)).is_equal(0)
			w.free()
		assert_int(kin).is_equal(cards * CritterOrbit.KIN_PER_CARD)


## 작은 나비도 저마다 한 칸: 벌레 하나에 셋이 따르면 네 칸, 겹치지 않는다.
func test_small_butterflies_take_their_own_seats() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	s.long_cards = 3
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/heavy.tres")
	add_child(foe)
	foe.set_physics_process(false)
	var w: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	w.kin = 3
	w.kin_bites = 6
	add_child(w)
	w.set_physics_process(false)
	w.add_to_group(CritterSkill.GROUP)
	w.target = foe
	CritterOrbit._at = -1
	assert_vector(CritterOrbit.slot_of(w)).is_equal(Vector2i(0, 4))
	for i in 60:
		CritterOrbit.tick(w, 1.0 / 60.0, foe.global_position - w.global_position, true)
	assert_int(w._kin.size()).is_equal(3)
	var at := w._kin.duplicate()
	at.append(w._sit)
	for i in at.size():
		for j in i:
			assert_float(at[i].distance_to(at[j])).is_greater(w.art_size * 0.7)
	w.hits = 6
	for i in 120:
		CritterOrbit.tick(w, 1.0 / 60.0, foe.global_position - w.global_position, true)
	assert_int(w._kin.size()).is_equal(0)
	CritterOrbit._at = -1
