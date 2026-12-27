extends GdUnitTestSuite
## 변형 고르기와 짝패 화면 (32): 쓸어버리기가 늘 왼쪽, 글이 패 안에 들어감, 짝패가 금테, 고른 뒤 이름이 한 번.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]


func _form(slot: StringName, side: StringName) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = StringName("%s_%s" % [slot, side])
	u.title = "해룡참 · 되짚어 베기"
	u.line = "지난 길을 한 번 더 또 벤다"
	u.side = side
	u.form_of = slot
	u.max_stacks = 1
	return u


func _pair(a: StringName, b: StringName) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = &"pair"
	u.title = "물결 탄 칼바람"
	u.line = "파도 끝에서 또 벤다"
	u.pair = [a, b] as Array[StringName]
	u.max_stacks = 1
	return u


func _cards(hero: String, vp: Vector2) -> UpgradeCards:
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	c.size = vp
	c.build = RunBuild.new()
	c.build.hero = load("res://data/heroes/%s.tres" % hero) as HeroData
	return c


func _seal() -> SealChoice:
	var s: SealChoice = auto_free(SealChoice.new())
	add_child(s)
	return s


func test_sweep_is_always_left_and_the_picked_one_comes_back() -> void:
	var s := _seal()
	var sweep := _form(&"tap", FormPairUiData.SWEEP)
	var focus := _form(&"tap", FormPairUiData.FOCUS)
	var got: Array = []
	s.chosen.connect(func(u: UpgradeDef, _major: bool) -> void: got.append(u))
	var third := UpgradeDef.new()
	s.open([third, focus, sweep] as Array[UpgradeDef], Vector2.ZERO, true, {})
	assert_array(s.cards.choices).is_equal([sweep, focus, third])
	s.pick(1)
	s.name_brush.skip()
	assert_array(got).contains_exactly([focus])
	assert_bool(get_tree().paused).is_false()


## 제 그림 열 장은 모두 있고, 이 가지에 있는 그 패는 변형이나 짝패다 (그려지는 것까지는 사진으로 본다).
func test_own_pictures_belong_to_forms_and_pairs() -> void:
	var art := FormPairUiData.get_default().art
	assert_int(art.size()).is_equal(10)
	for id: StringName in art:
		assert_object(art[id] as Texture2D).override_failure_message(String(id)).is_not_null()
	for id: String in HEROES:
		for u: UpgradeDef in (load("res://data/heroes/%s.tres" % id) as HeroData).major_pool.upgrades:
			if art.has(u.id):
				assert_bool(FormPairArt.special(u)).override_failure_message(String(u.id)).is_true()


## 짝패는 제 패에 두 기술과 한 줄이 다 있으니, 밑에 옛 짝 미리보기(금 줄과 같은 글)를 또 달지 않는다.
func test_a_pair_card_has_no_old_pair_preview() -> void:
	var c := _cards("yi_sun_sin", Vector2(1080, 2400))
	for u: UpgradeDef in c.build.hero.major_pool.upgrades + c.build.hero.upgrade_pool.upgrades:
		if FormPairArt.is_pair(u):
			assert_object(c.pair_of(u)).override_failure_message(String(u.id)).is_null()


## 네 영웅의 기술마다 그림이 있고, 세로 폰·폴드·16:9에서 글이 패 안에 겹치지 않게 들어간다.
func test_words_fit_and_every_skill_has_a_picture() -> void:
	var bad := PackedStringArray()
	for id: String in HEROES:
		for vp: Vector2 in [Vector2(720, 1600), Vector2(720, 1280), Vector2(1420, 1280)]:
			for slot in SLOTS:
				var c := _cards(id, vp)
				assert_object(FormPairArt.skill_at(c.build, slot).icon).is_not_null()
				var two: Array[UpgradeDef] = [_form(slot, FormPairUiData.SWEEP), _form(slot, FormPairUiData.FOCUS)]
				two.append(c.build.hero.upgrade_pool.upgrades[0])
				c.open(two, true, {})
				_fit(c, bad)
				var p := _pair(slot, SLOTS[(SLOTS.find(slot) + 1) % 4])
				var pool := c.build.hero.upgrade_pool.upgrades
				c.open([pool[0], p, pool[1]] as Array[UpgradeDef], false, {})
				_fit(c, bad)
	assert_array(bad).is_empty()


func _fit(c: UpgradeCards, bad: PackedStringArray) -> void:
	for i in c.choices.size():
		var r := c.card_rect(i)
		var rows := UpgradeCardLayout.rows(c, c.choices[i], r)
		for a in rows.size():
			var box: Rect2 = rows[a]["box"]
			if not r.grow(-2.0).encloses(box):
				bad.append("%s '%s' 넘침" % [c.choices[i].id, rows[a]["text"]])
			for b in range(a + 1, rows.size()):
				if box.intersects(rows[b]["box"]):
					bad.append("%s '%s' 겹침" % [c.choices[i].id, rows[a]["text"]])


func test_pair_is_marked_and_form_words_have_no_numbers_or_dots() -> void:
	var c := _cards("yi_sun_sin", Vector2(720, 1600))
	var p := _pair(&"dash", &"charge")
	assert_int(c.tier_of(p)).is_equal(CardTier.Tier.PAIR)
	assert_int(c.tier_of(c.build.hero.upgrade_pool.upgrades[0])).is_not_equal(CardTier.Tier.PAIR)
	c.open([_form(&"tap", FormPairUiData.SWEEP), _form(&"tap", FormPairUiData.FOCUS)] as Array[UpgradeDef], true, {})
	var rows := UpgradeCardLayout.rows(c, c.choices[0], c.card_rect(0))
	assert_str(rows[0]["text"]).is_equal(FormPairUiData.get_default().sweep_word)
	assert_str(rows[1]["text"]).is_equal("되짚어 베기")
	assert_str(c.head_text()).contains("해룡참")


## 변형·짝패가 섞여도 손의 크기는 평소와 같고, 이름과 한 줄은 저마다 한 줄이다.
func test_a_special_hand_is_the_usual_size() -> void:
	for vp: Vector2 in [Vector2(720, 1600), Vector2(1420, 1280)]:
		var c := _cards("yi_sun_sin", vp)
		var plain: Array[UpgradeDef] = []
		for u in c.build.hero.upgrade_pool.upgrades:
			if u.id in [&"haeryong_wide", &"swift", &"haeil_more"]:
				plain.append(u)
		c.open(plain, false, {})
		var usual := c.card_rect(0).size
		c.open([plain[0], _pair(&"dash", &"charge"), plain[1]] as Array[UpgradeDef], false, {})
		assert_vector(c.card_rect(1).size).is_equal_approx(usual, Vector2.ONE)
		assert_int(UpgradeCardLayout.rows(c, c.choices[1], c.card_rect(1)).size()).is_equal(3)
		for major: bool in [true, false]:  # 큰 변형으로 열어도 평소 크기
			c.open([_form(&"tap", FormPairUiData.SWEEP), _form(&"tap", FormPairUiData.FOCUS), plain[0]] as Array[UpgradeDef], major, {})
			assert_vector(c.card_rect(1).size).is_equal_approx(usual, Vector2.ONE)
			assert_int(UpgradeCardLayout.rows(c, c.choices[1], c.card_rect(1)).size()).is_equal(3)
			assert_int(c.tier_of(plain[0])).is_equal(CardTier.Tier.SKILL)
			assert_str(c.head_text()).contains("해룡참")


## 변형은 구리 바탕, 짝패는 밝은 노란 금 바탕, 평소 패는 검은 옻칠에 상아 이름 (금색은 특별한 패만, 12-27).
func test_tier_colours_tell_forms_and_pairs_apart() -> void:
	var c := _cards("yi_sun_sin", Vector2(720, 1600))
	var d := CardTierData.get_default()
	var form := _form(&"tap", FormPairUiData.SWEEP)
	var pair := _pair(&"dash", &"charge")
	var plain := c.build.hero.upgrade_pool.upgrades[0]
	c.open([form, pair, plain] as Array[UpgradeDef], false, {})
	var cols: Array = c.choices.map(func(u: UpgradeDef) -> Color:
		return UpgradeCardLayout.rows(c, u, c.card_rect(0)).filter(func(x: Dictionary) -> bool: return x["role"] == UpgradeCardLayout.Role.NAME)[0]["color"])
	assert_array(cols).is_equal([d.name_color(CardTier.Tier.MAJOR), d.name_color(CardTier.Tier.PAIR), UiStyle.PAPER])
	var fills: Array = c.choices.map(func(u: UpgradeDef) -> Color: return d.fill_of(c.tier_of(u)))
	assert_that(fills[2]).is_equal(UiStyle.LACQUER)
	assert_float(fills[1].get_luminance() - fills[0].get_luminance()).is_greater(0.3)  # 멀리서도 밝기부터 갈린다
	assert_float(fills[0].get_luminance() - fills[2].get_luminance()).is_greater(0.1)
	for t: int in [CardTier.Tier.COMMON, CardTier.Tier.SKILL, CardTier.Tier.PAIR, CardTier.Tier.MAJOR]:  # 글씨가 바탕 위에서 읽힌다 (대비 4.5)
		for ink: Color in [d.name_color(t), d.body_color(t)]:
			var a := ink.srgb_to_linear().get_luminance() + 0.05
			var b := d.fill_of(t).srgb_to_linear().get_luminance() + 0.05
			assert_float(maxf(a, b) / minf(a, b)).is_greater(4.5)
	assert_that(CardTier.tint(plain, UiStyle.PAPER)).is_equal(UiStyle.PAPER)


## 동그란 표시는 그림 안쪽에 통째로 들어온다 (모서리 밖으로 나가 패 테에 닿지 않게).
func test_the_round_mark_stays_inside_the_picture() -> void:
	var d := CardTierData.get_default()
	var r := Rect2(10, 20, 184, 184)
	var reach := r.size.x * d.badge_r / (1.0 - d.art_trim * 2.0)
	var gap := r.end - FormPairArt.badge_center(r) - Vector2(reach, reach)
	assert_float(gap.x).is_between(6.0, 8.0)
	assert_float(gap.y).is_between(6.0, 8.0)


## 채움 패(약초 · 방패)와 기술 패의 그림에는 동그란 표시가 없다: 빈 고리를 그리지 않게.
func test_only_marked_pictures_get_a_round_mark() -> void:
	assert_bool(FormPairArt.has_mark(FillerCard.new())).is_false()
	for u: UpgradeDef in (load("res://data/heroes/yi_sun_sin.tres") as HeroData).upgrade_pool.upgrades:
		if u.id in [&"swift", &"blade", &"vitality"]:
			assert_bool(FormPairArt.has_mark(u)).override_failure_message(String(u.id)).is_true()
		elif u.id == &"haeryong_wide":
			assert_bool(FormPairArt.has_mark(u)).is_false()


## 쌓인 패를 합쳐 여러 칸이 차는 손은 제목이 그렇다고 말하고, 폰 폭 한 줄에 들어간다. 변형 손의 제목은 그대로.
func test_the_title_says_when_a_pick_fills_more_than_one() -> void:
	var c := _cards("yi_sun_sin", Vector2(720, 1600))
	var pool := c.build.hero.upgrade_pool.upgrades
	var hand: Array[UpgradeDef] = []
	hand.assign(pool.filter(func(u: UpgradeDef) -> bool: return u.max_stacks == 3).slice(0, 3))
	assert_int(hand.size()).is_equal(3)
	for head: String in UpgradeCardLayout.TITLES:
		assert_float(UiStyle.TITLE_FONT.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x).is_less_equal(688.0)
	c.open(hand, false, {}, 1)
	assert_str(c.head_text()).is_equal("강화를 하나 고르세요")
	var most := {}
	for u in hand:
		most[u.id] = c._top(u) - 1
	c.open(hand, false, most, 2)  # 남은 칸이 하나뿐이면 두 칸이라고 말하지 않는다
	assert_str(c.head_text()).is_equal("강화를 하나 고르세요")
	c.open(hand, false, {}, 2)
	assert_str(c.head_text()).is_equal("패 두 장 몫! 두 칸씩 찹니다")
	c.open([_form(&"tap", FormPairUiData.SWEEP), _form(&"tap", FormPairUiData.FOCUS)] as Array[UpgradeDef], false, {}, 2)
	assert_str(c.head_text()).contains("해룡참")


## 두 그림을 가르는 물결은 그림 칸을 위에서 아래까지 지난다.
func test_the_cut_runs_top_to_bottom() -> void:
	var r := Rect2(10, 20, 184, 184)
	var line := FormPairArt.cut_line(r)
	assert_float(line[0].y).is_equal_approx(r.position.y, 0.01)
	assert_float(line[line.size() - 1].y).is_equal_approx(r.end.y, 0.01)
	for p in line:
		assert_bool(r.has_point(p) or is_equal_approx(p.y, r.end.y)).is_true()


## 이름은 변형·짝패만: 다 써질 때까지 판은 멈춘 채이고, 그다음 한 번만 받는다.
func test_the_fight_waits_for_the_name_of_special_cards_only() -> void:
	var s := _seal()
	var got: Array[UpgradeDef] = []
	s.chosen.connect(func(u: UpgradeDef, _m: bool) -> void: got.append(u))
	var plain := UpgradeDef.new()
	plain.title = "발놀림"
	s.open([plain] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	assert_bool(s.name_brush.busy()).is_false()
	assert_array(got).is_equal([plain])  # 평소 패는 바로
	var pair := _pair(&"dash", &"charge")
	s.open([plain, pair] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(1)
	var paused := get_tree().paused
	var open := s.is_open()
	var early := got.size()
	assert_str(s.name_brush.text).is_equal("물결 탄 칼바람")
	assert_that(s.name_brush.tint).is_equal(CardTierData.get_default().color_of(CardTier.Tier.PAIR))
	assert_bool(s.cards.visible).is_false()
	var d := FormPairUiData.get_default()
	s.name_brush.step(d.name_write)
	assert_float(s.name_brush.written()).is_equal_approx(1.0, 0.001)
	assert_float(s.name_brush.alpha()).is_equal(1.0)
	s.name_brush.step(d.name_hold + d.name_out)
	var after := get_tree().paused
	get_tree().paused = false
	assert_bool(paused and open).is_true()
	assert_int(early).is_equal(1)
	assert_bool(after or s.is_open() or s.name_brush.busy()).is_false()
	assert_array(got).is_equal([plain, pair])
	assert_float(d.name_write + d.name_hold + d.name_out).is_less_equal(0.65)


## 누르면 바로 넘어가고, 판이 끝나 닫히면 받지 않은 채 거둔다.
func test_a_tap_skips_the_name_and_closing_drops_it() -> void:
	var s := _seal()
	var got: Array[UpgradeDef] = []
	s.chosen.connect(func(u: UpgradeDef, _m: bool) -> void: got.append(u))
	var pair := _pair(&"dash", &"charge")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	s.open([pair] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	s.name_brush._input(tap)
	assert_array(got).is_equal([pair])
	assert_bool(s.is_open()).is_false()
	s.open([pair] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	s.pick(0)  # 봇이 또 골라도 넘어갈 뿐
	assert_int(got.size()).is_equal(2)
	s.open([pair] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	s.close()
	var paused := get_tree().paused
	get_tree().paused = false
	s.name_brush.step(2.0)
	assert_bool(paused or s.name_brush.busy() or s.is_open()).is_false()
	assert_int(got.size()).is_equal(2)


## 자료가 max_stacks를 빠뜨려도 점이 없고, 긴 이름은 화면 안에 들어간다.
func test_no_dots_and_long_names_stay_on_screen() -> void:
	var p := _pair(&"dash", &"charge")
	p.max_stacks = 3
	assert_bool(UpgradeCardLayout.has_dots(p)).is_false()
	var long := "물결을 타고 멀리 나가는 칼바람"
	var px := FormNameBrush.fit(long, 720.0)
	assert_int(px).is_less(FormPairUiData.get_default().name_px)
	assert_float(UiStyle.TITLE_FONT.get_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x).is_less_equal(576.0)


## 빠진 자료(모르는 칸, 짝 하나, 빈 짝)로 그려도 멈추지 않는다.
func test_odd_data_still_draws() -> void:
	var c := _cards("yi_sun_sin", Vector2(720, 1600))
	if not c.is_inside_tree():
		add_child(c)
	var odd := _pair(&"dash", &"nothing")
	var lone: Array[StringName] = [&"dash"]
	var one := _pair(&"dash", &"charge")
	one.pair = lone
	c.open([odd, one, _form(&"nothing", FormPairUiData.SWEEP)] as Array[UpgradeDef], false, {})
	c.step(1.0)
	var drawn := [0]
	c.draw.connect(func() -> void: drawn[0] += 1)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(drawn[0]).is_greater(0)
