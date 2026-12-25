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


## 굵기의 끝은 보통 74 · 어려움 80 (사용자 12-21, 29의 끝), 장마다 고르게 굵어지고 길이는 예전 곡선 그대로 (32).
func test_width_ends_at_74_and_80_in_even_steps() -> void:
	var g := SkillGrowthData.get_default()
	var mode := SkillGrowthData.mode
	var card: UpgradeDef = YI.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"pado_long")[0]
	for m in [0, 1, 2]:
		SkillGrowthData.mode = m
		var top := g.row_full()
		var last := 0.0
		for k in top + 1:
			var d := (YI.kit.dash as PadoSkill).duplicate() as PadoSkill
			for i in k:
				d.width *= card.mods[0].value
			d.vfx_level = SkillRows.level_for(k, 0)
			var s := g.scaled_def(d) as PadoSkill
			assert_float(s.length).is_equal_approx(d.length * d.growth_size[k], 0.1)
			if k > 0:
				assert_float(s.width - last).is_equal_approx((74.0 - 35.2) / 3.0 if m == 0 else (80.0 - 35.2) / 4.0, 0.2)
			else:
				assert_float(s.width).is_equal_approx(35.2, 0.1)
			last = s.width
		assert_float(last).is_equal_approx(74.0 if m == 0 else 80.0, 0.1)
	SkillGrowthData.mode = mode


## 완성에 큰 패(변형)를 무엇이든 다 얹어도 그 끝을 안 넘는다 ('넓은 파도'는 폭 1.5배라 111까지 갔다, 32).
func test_width_never_passes_the_end_with_every_form() -> void:
	var g := SkillGrowthData.get_default()
	var mode := SkillGrowthData.mode
	for m in [0, 1, 2]:
		SkillGrowthData.mode = m
		var b := RunBuild.new()
		b.own = false
		b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
			if u.id in [&"pado_long", &"pado_more"]:
				for i in g.row_full():
					b.apply(u)
		assert_float((g.scaled_def(b.hero.kit.dash) as PadoSkill).width).is_less_equal(74.1 if m == 0 else 80.1)
		for u: UpgradeDef in b.hero.major_pool.upgrades:
			if u.form_of == &"dash":
				b.apply(u)
				var w := (g.scaled_def(b.hero.kit.dash) as PadoSkill).width
				print("[pado-end] 난이도 %d %s 폭 %.1f" % [m, u.id, w])
				assert_float(w).override_failure_message("%s %.1f" % [u.id, w]).is_less_equal(74.1 if m == 0 else 80.1)
	SkillGrowthData.mode = mode


## 넓게 0장이면 많이를 몇 장 모아도 띠 자리·굵기가 예전 셈 그대로.
func test_bands_stay_as_they_were_without_wide_cards() -> void:
	var g := SkillGrowthData.get_default()
	for many in 5:
		var d := (YI.kit.dash as PadoSkill).duplicate() as PadoSkill
		d.vfx_level = SkillRows.level_for(0, many)
		var s := g.scaled_def(d) as PadoSkill
		assert_float(s.spread()).is_equal(0.0)
		for n in 6:
			assert_float(absf(s.band_off(n))).is_equal_approx(s.band_gap() * ceilf(n * 0.5), 0.01)
			assert_float(s.band_w(n)).is_equal_approx(s.width * s.hit_band_k * (1.0 + s.hit_band_grow * n), 0.01)
