extends GdUnitTestSuite
## 순신 2번 파도격 '연파' (12-25 메인 30): 한 번 더 + 지나간 길이 곧 한 번 더 울린다 (옛 '긴 물길'의 되울림을 '많이' 쪽으로, 숨은 피해 % 없이).

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _card() -> UpgradeDef:
	for u in YI.upgrade_pool.upgrades:
		if u.id == &"pado_more":
			return u
	return null


func test_each_stack_adds_a_hit_and_an_echo() -> void:
	var b := RunBuild.new()
	b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var d := b.hero.kit.dash as PadoSkill
	var hits := d.hit_count
	var e0 := d.echo_ratio
	var u: UpgradeDef = null
	for x in b.hero.upgrade_pool.upgrades:
		if x.id == &"pado_more":
			u = x
	for n in range(1, 4):
		b.apply(u)
		assert_int(d.hit_count).is_equal(hits + n)
		assert_float(d.echo_ratio).is_equal_approx(e0 + 0.25 * n, 0.001)


func test_card_text_shows_the_echo() -> void:
	assert_str(_card().description).contains("한 번 더 울린다")
	assert_int(_card().max_stacks).is_equal(3)


## 넓은 물길 (31): 장마다 바깥 띠가 더 벌어져 맞는 끝(적 몸까지)에 닿고, 넘지 않는다. 0장은 예전 그대로.
func test_wide_cards_spread_the_bands_to_the_hit_edge() -> void:
	var g := SkillGrowthData.get_default()
	var was := 0.0
	for k in 4:
		var h := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate(true) as HeroData
		var d := h.kit.dash as PadoSkill
		var card: UpgradeDef = h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"pado_long")[0]
		for i in k:
			d.width *= card.mods[0].value
		d.vfx_level = SkillRows.level_for(k, 0)
		var s := g.scaled_def(d) as PadoSkill
		var far := 0.0
		for n in 6:
			far = maxf(far, absf(s.band_off(n)) + s.band_w(n) * 0.5 if n < 3 or k == 3 else 0.0)
		print("[pado] 넓게 %d장 폭 %.1f 바깥 띠 끝 %.1f / 맞는 끝 %.1f" % [k, s.width, far, s.width * 0.5 + 20.0])
		assert_float(far).is_greater(was + 2.0)
		if k < 3:
			assert_float(far).is_less_equal(s.width * 0.5 + 20.5)
		was = far
	assert_float(was).is_greater(40.0)
