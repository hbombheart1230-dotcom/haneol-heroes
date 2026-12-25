extends GdUnitTestSuite
## 사임당 패 그림 (31): 화폭 넓게 = 매화 가지, 풀벌레 많이 = 벌레가 커 보임, 발묵 거듭 번짐 = 앞 먹을 걷는다. 그림만 바뀌고 0장은 그대로.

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


func test_long_card_makes_the_worm_look_bigger_only() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.tap as CritterSkill
	var bare: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	s.long_cards = 3
	var fed: SummonCritter = auto_free(s.make_critter(c, SummonCritter.Kind.BUTTERFLY, s.butterfly_art, 5.0, s.bites))
	assert_float(bare.art_size).is_equal(s.critter_size)
	assert_float(bare.perch).is_equal(0.0)
	assert_float(fed.art_size).is_greater(bare.art_size * 1.3)
	assert_float(fed.touch_radius).is_equal(bare.touch_radius)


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
