extends GdUnitTestSuite
## 패 고르기 화면 글자 예열 (UpgradeCardWarm): 패 창이 열릴 때 그려지는 글자가 모두 판 시작 예열에 그 글꼴·크기·테두리로 들어 있다.
## 패 창이 열리는 틀에 처음 보는 글자를 그리느라 S20 release에서 52~59ms 멈칫했다 (끊김 12-08).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const VIEW_W := 720.0


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


## [글꼴, px, 테두리] → 그 예열 글 (모두 이어 붙임).
func _index(list: Array) -> Dictionary:
	var out := {}
	for t: Array in list:
		var key := [t[0], int(t[2]), int(t[3])]
		out[key] = String(out.get(key, "")) + String(t[1])
	return out


func _missing(idx: Dictionary, font: Font, text: String, px: int, outline: int) -> String:
	var have: String = idx.get([font, px, outline], "")
	var miss := ""
	for ch in Loc.t(text):
		if ch != " " and not have.contains(ch) and not miss.contains(ch):
			miss += ch
	return miss


## 실제로 연 패 화면(셋씩)의 모든 글 줄·띠·이름 띠 글자가 예열에 있다: 처음·가진 단계·무리 모두 가짐(짝·갈래 줄), 한 번에 1·2단계.
func test_open_cards_are_fully_warmed() -> void:
	var bad := PackedStringArray()
	for id in HEROES:
		var hero := _hero(id)
		var idx := _index(UpgradeCardWarm.texts(hero, VIEW_W))
		for title: String in UpgradeCardLayout.TITLES:
			bad.append_array([] if _missing(idx, UiStyle.TITLE_FONT, title, 46, 8) == "" else [title])
		var b := RunBuild.new()
		b.hero = hero.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		for major in [false, true]:
			var pool: UpgradePool = b.hero.major_pool if major else b.hero.upgrade_pool
			if pool == null:
				continue
			for i in range(0, pool.upgrades.size(), 3):
				var pick: Array[UpgradeDef] = []
				for j in 3:
					pick.append(pool.upgrades[(i + j) % pool.upgrades.size()])
				for state in ["new", "held", "all"]:
					for gain in [1, 2]:
						bad.append_array(_check(idx, b, pool, pick, major, state, gain, id))
	assert_array(bad).is_empty()


func _check(idx: Dictionary, b: RunBuild, pool: UpgradePool, pick: Array[UpgradeDef], major: bool, state: String, gain: int,
		id: String) -> PackedStringArray:
	var bad := PackedStringArray()
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	c.size = Vector2(VIEW_W, 1600)
	c.build = b
	var stacks := {}
	var own: Array = pool.upgrades if state == "all" else (pick if state == "held" else [])
	for u: UpgradeDef in own:
		stacks[u.id] = maxi(u.max_stacks - 1, 0)
	c.open(pick, major, stacks, gain)
	for k in pick.size():
		var u := pick[k]
		var r := c.card_rect(k)
		var band := c.band_of(u)
		var m := _missing(idx, UiStyle.BODY_FONT, band[0], c.fit_px(band[0], r.size.x - 12.0, c.band_px), 6)
		var nb := CardTier.name_band_text(r.size.x, c.tier_of(u), c.level_text(u))
		m += _missing(idx, UiStyle.BODY_FONT, nb[0], nb[1], 0)
		for it in UpgradeCardLayout.rows(c, u, r):
			if it["role"] == UpgradeCardLayout.Role.LEVEL:
				continue
			m += _missing(idx, it["font"], it["text"], it["px"], 6)
		if m != "":
			bad.append("%s %s major=%s %s gain=%d: %s" % [id, u.id, major, state, gain, m])
	return bad


## 원본 영웅 자료는 그대로 (사본으로 계산), 영웅이 없으면 빈 목록, 판 시작 예열(TextWarm)에 들어간다.
func test_reads_only_and_joins_text_warm() -> void:
	var hero := _hero("shin_saimdang")
	var before := var_to_str(hero.upgrade_pool.upgrades.size()) + hero.upgrade_pool.upgrades[0].title + str(hero.attack.get_instance_id())
	var list := UpgradeCardWarm.texts(hero, VIEW_W)
	assert_int(list.size()).is_greater(3)
	assert_str(var_to_str(hero.upgrade_pool.upgrades.size()) + hero.upgrade_pool.upgrades[0].title + str(hero.attack.get_instance_id())).is_equal(before)
	assert_array(UpgradeCardWarm.texts(null, VIEW_W)).is_empty()
	var full := TextWarm.texts(hero, null, VIEW_W)
	var first := hero.upgrade_pool.upgrades[0]
	var title: String = Loc.t(first.word if first.word != "" else (first.line if first.line != "" else first.description))
	var found := false
	for t: Array in full:
		if int(t[3]) == 6 and String(t[1]).contains(title.left(1)):
			found = true
	assert_bool(found).is_true()


## 짝 등급 이름 띠는 상대 패를 가져야만 나온다 — 그 글·크기도 예열에 (독립 검토 1).
func test_pair_tier_name_band_is_warmed() -> void:
	var hero := _hero("yi_sun_sin")
	var idx := _index(UpgradeCardWarm.texts(hero, VIEW_W))
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	c.size = Vector2(VIEW_W, 1600)
	var u: UpgradeDef = hero.upgrade_pool.upgrades[0]
	var list: Array[UpgradeDef] = [u, u, u]
	c.choices = list
	var w := c.card_rect(0).size.x
	for gain in [1, 2, 3]:
		c.gain = gain
		var nb := CardTier.name_band_text(w, CardTier.Tier.PAIR, c.level_text(u))
		assert_str(_missing(idx, UiStyle.BODY_FONT, nb[0], nb[1], 0)).is_empty()
