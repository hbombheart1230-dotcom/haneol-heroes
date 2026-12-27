extends GdUnitTestSuite
## 사임당 패 그림 (31): 풀벌레 = 모인 벌레가 둘레를 돎, 발묵 거듭 번짐 = 앞 먹을 걷는다. 그림만 바뀌고 0장은 그대로.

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


func test_worm_cards_never_make_the_worm_bigger_than_a_body() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	var bare: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	s.long_cards = 3
	s.critter_size *= 1.5
	var fed: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	assert_float(bare.perch).is_equal(0.0)
	assert_bool(bare.vary).is_false()
	assert_float(fed.art_size).is_less_equal(CritterSkill.ART_MAX)
	s.spill = 2
	var full: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	assert_float(full.art_size).is_greater_equal(CritterSkill.FULL_SIZE)  # 완성은 29만큼 큰 나비
	assert_bool(fed.vary).is_true()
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
		assert_bool(z.quiet_end).is_true()  # 끝날 때 큰 한 방(검은 자국)은 29처럼 없다
	for z in wet:
		z.free()


## 완성 (32): 따로 튀는 얼룩 없이 같은 길의 같은 웅덩이가 더 세다. 고른 변형이 있으면 0장 폭 그대로.
func test_finished_ink_is_the_same_path_and_width() -> void:
	var c := _ctx()
	var got := []
	for k in 3:  # 완성 전 · 완성 · 변형
		var ink := c.player.hero.kit.dash.duplicate() as InkBleedSkill
		ink.finish_ratio = 0.0 if k == 0 else 1.5
		ink.spatter_ratio = 1.0 if k == 2 else 0.0
		c.player.global_position = Vector2(c.player.hero.dash_distance, 0)
		c.player.set("_dash_start_pos", Vector2.ZERO)
		c.skill = ink
		ink.cast(c, 0.0)
		for i in 15:
			await get_tree().physics_frame
		var zones := get_children().filter(func(z: Node) -> bool: return z is DamageZone)
		got.append([zones.size(), (zones[0] as DamageZone).radius, (zones[0] as DamageZone).damage, zones.map(func(z: DamageZone) -> Vector2: return z.global_position)])
		for z: Node in zones:
			z.free()
	assert_int(got[1][0]).is_equal(got[0][0])
	assert_array(got[1][3]).is_equal(got[0][3])
	assert_float(got[1][1]).is_equal_approx(float(got[0][1]), 0.01)
	assert_int(got[1][2]).is_greater(got[0][2])
	assert_array(got[2]).is_equal(got[0])


## 빨리 마르는 먹도 치는 동안은 보인다 (독립 검토 12-25).
func test_ink_stays_visible_while_it_hits() -> void:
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


func _foe(path: String, at: Vector2) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load(path)
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


func _worms() -> Array:
	return get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(w: Node) -> bool: return not w.is_queued_for_deletion())


## 많이 패 = 화면의 벌레 수: 벌레가 몇이든 한 장에 작은 나비 하나씩. 늘어난 입은 그 나비들이 물고, 입의 합은 그대로다.
func test_many_cards_bring_small_butterflies_that_bite_the_extra_bites() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	var base := s.bites
	for worms in [2, 4, 6]:
		s.count = worms
		s.max_alive = worms * 2
		for cards in [0, 1, 4]:
			s.long_cards = cards
			s.bites = base + cards * s.long_bites
			s.cast(c, 0.0)
			var little := 0
			var sum := 0
			for w: SummonCritter in _worms():
				little += 1 if w.little else 0
				sum += w.bites
				if not w.little:
					assert_int(w.bites).is_equal(base)
					assert_int(w.pile_bites).is_equal(s.bites)
				w.free()
			assert_int(little).is_equal(cards * CritterSkill.LITTLES)
			assert_int(sum).is_equal(worms * s.bites)


## 모으기가 켜진 벌레는 대장이 떨쳐 내면 죽지 않고 졸병에게 흩어진다 (입이 남은 동안 또). 입을 다 썼을 때, 졸병이 없을 때, 패가 없을 때는 예전처럼 사라진다.
func test_shaken_worm_spends_the_rest_on_the_crowd() -> void:
	var c := _ctx()
	var boss := _foe("res://data/enemies/boss_general.tres", Vector2(100, 0))
	var soldier := _foe("res://data/enemies/waegun_soldier.tres", Vector2(320, 0))
	var foes: Array = [boss, soldier]
	c.enemy_source = func() -> Array: return foes
	var s := c.player.hero.kit.tap as CritterSkill
	for row: Array in [[2, true, true], [2, false, false], [0, true, false]]:  # [많이 장, 졸병이 있나, 흩어지나]
		s.long_cards = row[0]
		s.bites = s.bites_base + row[0] * s.long_bites
		foes.assign([boss, soldier] if row[1] else [boss])
		var w := s.make_critter(c, SummonCritter.Kind.BUTTERFLY, null, 9.0, s.bites)
		w.add_to_group(CritterSkill.GROUP)
		add_child(w)
		w.set_physics_process(false)
		w.global_position = boss.global_position
		w.pick_target()
		assert_object(w.target).is_same(boss)
		w.shaken(boss)
		assert_bool(w.is_queued_for_deletion()).override_failure_message(str(row)).is_equal(not row[2])
		if row[2]:
			assert_object(w.target).is_same(soldier)
			assert_float(w.global_position.distance_to(boss.global_position)).is_greater(boss.body_radius * boss.size_mult + w.shake_margin)
			w.shaken(boss)
			assert_bool(w.is_queued_for_deletion()).is_false()
			w.hits = w.bites
			w.shaken(boss)
			assert_bool(w.is_queued_for_deletion()).is_true()
		w.free()


## 작은 나비는 졸병부터 물고, 대장만 있으면 대장을 문다. 쌓임에는 안 든다.
func test_small_butterflies_go_for_the_crowd_and_never_pile() -> void:
	var c := _ctx()
	var boss := _foe("res://data/enemies/boss_general.tres", Vector2(60, 0))
	var soldier := _foe("res://data/enemies/waegun_soldier.tres", Vector2(300, 0))
	var foes: Array = [boss, soldier]
	c.enemy_source = func() -> Array: return foes
	var s := c.player.hero.kit.tap as CritterSkill
	s.long_cards = 2
	s.bites = s.bites_base + 4
	s.cast(c, 0.0)
	for w: SummonCritter in _worms():
		w.set_physics_process(false)
		w.global_position = boss.global_position
		assert_object(w.pick_target()).is_same(soldier if w.little else boss)
	assert_int(CritterPile.on_body(get_tree(), c.player, boss).size()).is_equal(s.count)
	foes.assign([boss])
	for w: SummonCritter in _worms():
		assert_object(w.pick_target()).is_same(boss)
	assert_int(CritterPile.on_body(get_tree(), c.player, boss).size()).is_equal(s.count)
	for w: Node in _worms():
		w.free()


## 물던 적이 풀린 바로 그 틱에 털려도 풀린 적을 건드리지 않는다 (출시 엔진은 풀린 것을 형 있는 인자로 넘기면 죽는다).
func test_shaken_right_after_its_foe_is_freed() -> void:
	var c := _ctx()
	var boss := _foe("res://data/enemies/boss_general.tres", Vector2(100, 0))
	c.enemy_source = func() -> Array: return [boss]
	var s := c.player.hero.kit.tap as CritterSkill
	for cards in [0, 2]:
		s.long_cards = cards
		var gone := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
		gone.data = load("res://data/enemies/waegun_soldier.tres")
		add_child(gone)
		var w := s.make_critter(c, SummonCritter.Kind.BUTTERFLY, null, 9.0, 4)
		add_child(w)
		w.set_physics_process(false)
		w.global_position = boss.global_position
		w.target = gone
		gone.free()
		w.shaken(boss)
		assert_bool(w.is_queued_for_deletion()).override_failure_message("%d장" % cards).is_true()
		w.free()


## 완성에서 자리가 모자라 작은 나비가 덜 나오면 (어려움·지옥 네 장씩: 큰 벌레 여섯) 졸병을 무는 한 입이 그만큼 크다. 정예·중장병·대장에게는 그대로.
func test_fourth_extra_bite_card_still_pays_on_the_crowd() -> void:
	var c := _ctx()
	var soldier := _foe("res://data/enemies/waegun_soldier.tres", Vector2(100, 0))
	var elite := _foe("res://data/enemies/elite_warrior_captain.tres", Vector2(-100, 0))
	var boss := _foe("res://data/enemies/boss_general.tres", Vector2(0, 200))
	var heavy := _foe("res://data/enemies/waegun_heavy.tres", Vector2(0, -100))
	c.enemy_source = func() -> Array: return [soldier, elite, boss, heavy]
	var s := c.player.hero.kit.tap as CritterSkill
	s.spill = 2
	s.max_alive = 20
	for row: Array in [[5, 3, 3, 1.0], [6, 4, 2, 2.0]]:  # [큰 벌레, 두 입 더 장, 작은 나비, 졸병 한 입 배율]
		s.count = row[0]
		s.long_cards = row[1]
		s.bites = s.bites_base + row[1] * s.long_bites
		s.cast(c, 0.0)
		var small := _worms().filter(func(w: SummonCritter) -> bool: return w.little)
		assert_int(small.size()).is_equal(row[2])
		var dealt := [0, 0, 0, 0]
		var plain := [0, 0, 0, 0]
		for w: SummonCritter in _worms():
			if not w.little:
				assert_float(w.troop_k).is_equal(1.0)
		var w0: SummonCritter = small[0]
		assert_float(w0.troop_k).is_equal_approx(row[3], 0.001)
		for i in 4:
			for k in 20:
				dealt[i] += w0.bite_damage([soldier, elite, boss, heavy][i])
			w0.troop_k = 1.0
			for k in 20:
				plain[i] += w0.bite_damage([soldier, elite, boss, heavy][i])
			w0.troop_k = row[3]
		assert_float(float(dealt[0]) / plain[0]).is_equal_approx(row[3], 0.1)
		for i in [1, 2, 3]:
			assert_int(absi(dealt[i] - plain[i])).is_less_equal(1)
		for w: Node in _worms():
			w.free()


## 완성: 중장병이 둘레에 있는 동안 졸병을 맡는 나비 (roam)는 졸병을 더 세게 문다. 중장병이 없거나, 큰 벌레거나, 대장에게서 흩어졌으면 그대로. 다른 졸병 배율과 겹치지 않는다 (32).
func test_roaming_butterflies_bite_harder_while_a_heavy_holds_the_rest() -> void:
	var c := _ctx()
	var heavy := _foe("res://data/enemies/waegun_heavy.tres", Vector2(0, -100))
	var soldier := _foe("res://data/enemies/waegun_soldier.tres", Vector2(200, 0))
	var foes := []
	c.enemy_source = func() -> Array: return foes
	var s := c.player.hero.kit.tap as CritterSkill
	s.spill = 2
	s.count = s.count_base + 3
	var took := {}
	for row: Array in [["plain", [soldier], true, false, 1.0], ["heavy", [heavy, soldier], true, false, 1.0], ["big", [heavy, soldier], false, false, 1.0], ["scattered", [heavy, soldier], true, true, 1.0], ["both", [heavy, soldier], true, false, 3.0]]:
		var w := s.make_critter(c, SummonCritter.Kind.BUTTERFLY, null, 9.0, 99)
		add_child(w)
		w.set_physics_process(false)
		w.global_position = soldier.global_position
		assert_float(w.side_k).is_equal(s.full_side_k)
		w.side_k = 3.0
		w.hop = 0.0
		foes.assign(row[1])
		w.roam = row[2]
		w.scattered = row[3]
		w.troop_k = row[4]
		var sum := 0
		for i in 10:
			soldier.health.current = soldier.health.max
			CritterBite.bite(w, soldier)
			sum += soldier.health.max - soldier.health.current
		took[row[0]] = float(sum)
		w.free()
	assert_float(took["heavy"] / took["plain"]).is_equal_approx(3.0, 0.4)
	assert_float(took["both"] / took["plain"]).is_equal_approx(3.0, 0.4)
	assert_float(took["big"]).is_equal_approx(took["plain"], 1.0)
	assert_float(took["scattered"]).is_equal_approx(took["plain"], 1.0)


## 갈라진 나비의 다섯 입은 완성만: 벌레 패 없는 화접도는 예전처럼 세 입.
func test_five_bite_split_is_only_for_the_finish() -> void:
	var c := _ctx()
	var foe := _foe("res://data/enemies/waegun_soldier.tres", Vector2(100, 0))
	c.enemy_source = func() -> Array: return [foe]
	var s := c.player.hero.kit.tap as CritterSkill
	s.spill = 2
	for cards in [0, 3]:
		s.long_cards = cards
		s.bites = s.bites_base + cards * s.long_bites
		s._split(foe, c, 5.0, 2, false)
		assert_int(_worms().size()).is_equal(2)
		for w: SummonCritter in _worms():
			assert_int(w.bites).is_equal(5 if cards > 0 else 3)
			w.free()


## 부를 때마다 작은 나비가 쌓이지 않는다: 한 번 부른 몫까지.
func test_small_butterflies_do_not_pile_up_without_foes() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	s.long_cards = 3
	for i in 5:
		s.cast(c, 0.0)
	assert_int(_worms().filter(func(w: SummonCritter) -> bool: return w.little).size()).is_equal(3 * CritterSkill.LITTLES)
	for w: Node in _worms():
		w.free()


## 발묵 넓게: 두께는 0장 그대로, 장마다 길이만 늘어 끝은 영웅에서 340 안 (사용자 12-26 "너무 두꺼워지면 멋이 없더라", 12-27 "길게는 해도").
func test_wide_ink_grows_longer_never_thicker() -> void:
	var c := _ctx()
	var ink := c.player.hero.kit.dash as InkBleedSkill
	var many := []
	var long := []
	for n in 5:
		for before in get_children():
			if before is DamageZone:
				before.free()
		var d := ink.duplicate() as InkBleedSkill
		d.width = ink.width * ink.growth_size[n]
		d.reach_add = 0.17 * n
		d.vfx_level = SkillRows.pack(0, n, 0) if n > 0 else 0
		c.player.global_position = Vector2(c.player.hero.dash_distance, 0)  # 실제 내닫기 길이
		c.player.set("_dash_start_pos", Vector2.ZERO)
		d.cast(c, 0.0)
		many.append(get_children().filter(func(z: Node) -> bool: return z is DamageZone).size())
		var zones: Array = get_children().filter(func(z: Node) -> bool: return z is DamageZone)
		# 그림: 0장은 그대로, 1장부터 붓길 한 줄이 진하고 웅덩이는 옅다
		assert_array(zones.map(func(z: DamageZone) -> float: return z.art_share)).is_equal(zones.map(func(_z: DamageZone) -> float: return 1.0 if n == 0 else d.wide_side_ink))
		assert_float((zones[0] as DamageZone).radius_end * 2.0).is_less(115.0 * 2.0)
		assert_float((zones[-1] as Node2D).global_position.distance_to(c.player.global_position)).is_less_equal(StrongestFoe.PICK + 0.1)
		long.append((zones[0] as Node2D).global_position.distance_to((zones[-1] as Node2D).global_position))
		for z: DamageZone in zones:
			assert_bool(z.color.is_equal_approx(ink.fx_color)).is_true()  # 먹 색은 늘 29의 그 색 (32)
	for n in range(1, 5):
		assert_float(long[n]).is_greater(long[n - 1] * 1.05)
		assert_int(many[n]).is_greater_equal(many[n - 1])
	assert_float(long[1] / long[0]).is_greater(1.25)
	assert_float(long[4] / long[0]).is_between(1.7, 1.9)
	for z in get_children():
		if z is DamageZone:
			z.free()
