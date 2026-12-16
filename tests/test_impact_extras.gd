extends GdUnitTestSuite
## 먹 튀김·일렁임 (12-16 '라'): 들어 있는 영웅만, 일렁임은 짧고, 입자는 한 번 터진다, 색은 먹·쪽빛 (빨강·금빛 아님).


func test_heroes_listed_and_others_skipped() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_bool(d.heroes.has("yi_sun_sin") and d.heroes.has("gwanggaeto")).is_true()
	var p: Player = auto_free(Player.new())
	p.hero = HeroData.new()
	p.hero.id = &"not_a_hero"
	assert_that(ImpactExtras.color_of(p)).is_null()
	p.hero.id = &"yi_sun_sin"
	assert_that(ImpactExtras.color_of(p)).is_not_null()


func test_shock_is_short_and_particles_one_shot() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_float(d.shock_time).is_less_equal(0.15)
	var p: InkBurstParticles = auto_free(InkBurstParticles.make(d, false, Vector2.RIGHT, Color.BLACK))
	assert_bool(p.one_shot).is_true()
	assert_int(p.amount).is_equal(d.hit_amount)


func test_colours_are_ink_not_red_or_gold() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	for h: Dictionary in d.heroes.values():
		var c: Color = h["color"]
		assert_bool(c.r <= c.b + 0.02 and c.v < 0.35).is_true()  # 짙은 먹·쪽빛
