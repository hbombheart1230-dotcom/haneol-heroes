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
	s.open([focus, sweep] as Array[UpgradeDef], Vector2.ZERO, true, {})
	assert_object(s.cards.choices[0]).is_same(sweep)
	s.pick(1)
	assert_array(got).contains_exactly([focus])
	assert_bool(get_tree().paused).is_false()


## 네 영웅의 기술마다 그림이 있고, 세로 폰·폴드·16:9에서 글이 패 안에 겹치지 않게 들어간다.
func test_words_fit_and_every_skill_has_a_picture() -> void:
	var bad := PackedStringArray()
	for id: String in HEROES:
		for vp: Vector2 in [Vector2(720, 1600), Vector2(720, 1280), Vector2(1420, 1280)]:
			for slot in SLOTS:
				var c := _cards(id, vp)
				assert_object(FormPairArt.skill_at(c.build, slot).icon).is_not_null()
				var two: Array[UpgradeDef] = [_form(slot, FormPairUiData.SWEEP), _form(slot, FormPairUiData.FOCUS)]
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


func test_pair_is_gold_and_form_words_have_no_numbers_or_dots() -> void:
	var c := _cards("yi_sun_sin", Vector2(720, 1600))
	var p := _pair(&"dash", &"charge")
	assert_int(c.tier_of(p)).is_equal(CardTier.Tier.PAIR)
	assert_int(c.tier_of(c.build.hero.upgrade_pool.upgrades[0])).is_not_equal(CardTier.Tier.PAIR)
	c.open([_form(&"tap", FormPairUiData.SWEEP), _form(&"tap", FormPairUiData.FOCUS)] as Array[UpgradeDef], true, {})
	var rows := UpgradeCardLayout.rows(c, c.choices[0], c.card_rect(0))
	assert_str(rows[0]["text"]).is_equal(FormPairUiData.get_default().sweep_word)
	assert_str(rows[1]["text"]).is_equal("되짚어 베기")
	assert_str(c.head_text()).contains("해룡참")


## 짝패가 섞여도 손의 높이는 평소와 같고, 이름과 한 줄은 저마다 한 줄이다.
func test_a_hand_with_a_pair_is_as_tall_as_usual() -> void:
	for vp: Vector2 in [Vector2(720, 1600), Vector2(1420, 1280)]:
		var c := _cards("yi_sun_sin", vp)
		var plain: Array[UpgradeDef] = []
		for u in c.build.hero.upgrade_pool.upgrades:
			if u.id in [&"haeryong_wide", &"swift", &"haeil_more"]:
				plain.append(u)
		c.open(plain, false, {})
		var usual := c.card_rect(0).size.y
		c.open([plain[0], _pair(&"dash", &"charge"), plain[1]] as Array[UpgradeDef], false, {})
		assert_float(c.card_rect(1).size.y).is_equal_approx(usual, 1.0)
		assert_int(UpgradeCardLayout.rows(c, c.choices[1], c.card_rect(1)).size()).is_equal(3)


## 밑에서 적이 겨누면 붓글씨의 먹이 걷히고, 끝나면 다시 짙어진다.
func test_the_brush_name_thins_over_a_warning() -> void:
	var b: FormNameBrush = auto_free(FormNameBrush.new())
	add_child(b)
	b.size = Vector2(720, 1600)
	b.write("검기 폭풍")
	b.step(0.2)
	assert_float(b._dim).is_equal(1.0)
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/chaser.tres")
	add_child(e)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.global_position = b.get_viewport().get_canvas_transform().affine_inverse() * b._band().get_center()
	e.attack.target_point = e.global_position
	e.attack.state = EnemyAttack.State.WINDUP
	b.step(0.2)
	assert_float(b._dim).is_equal_approx(TellUnderUi.DIM, 0.01)
	e.attack.state = EnemyAttack.State.READY
	b.step(0.2)
	assert_float(b._dim).is_equal(1.0)


## 두 그림을 가르는 물결은 그림 칸을 위에서 아래까지 지난다.
func test_the_cut_runs_top_to_bottom() -> void:
	var r := Rect2(10, 20, 184, 184)
	var line := FormPairArt.cut_line(r)
	assert_float(line[0].y).is_equal_approx(r.position.y, 0.01)
	assert_float(line[line.size() - 1].y).is_equal_approx(r.end.y, 0.01)
	for p in line:
		assert_bool(r.has_point(p) or is_equal_approx(p.y, r.end.y)).is_true()


## 이름은 변형·짝패만, 한 번 쓰고 사라진다.
func test_the_name_is_written_once_for_special_cards_only() -> void:
	var s := _seal()
	var plain := UpgradeDef.new()
	plain.title = "발놀림"
	s.open([plain] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	assert_bool(s.name_brush.busy()).is_false()
	s.open([_pair(&"dash", &"charge")] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	assert_str(s.name_brush.text).is_equal("물결 탄 칼바람")
	var d := FormPairUiData.get_default()
	s.name_brush.step(d.name_write)
	assert_float(s.name_brush.written()).is_equal_approx(1.0, 0.001)
	assert_float(s.name_brush.alpha()).is_equal(1.0)
	s.name_brush.step(d.name_hold + d.name_out)
	assert_bool(s.name_brush.busy()).is_false()
