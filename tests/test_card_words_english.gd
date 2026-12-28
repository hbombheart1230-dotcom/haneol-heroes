extends GdUnitTestSuite
## 패의 큰 말 (UpgradeDef.word)의 영어: 패 "한 번 더"가 칭호 번역 "Faster Still"을 빌려 쓰던 것 (31). 말마다 패 글(upgrades.po)에 제 영어가 있고 칭호와 섞이지 않는다.
## [card-word] 줄에 네 영웅 패가 실제로 그리는 영어를 남긴다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const CARD_PO := "res://data/i18n/en/upgrades.po"


func after_test() -> void:
	Loc.apply(Loc.KO)


## [영웅, 패] 목록 (큰 말이 있는 것 모두, 완성 포함).
func _words() -> Array:
	var out: Array = []
	for h: String in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		for u: UpgradeDef in hero.upgrade_pool.upgrades + hero.major_pool.upgrades:
			if u.word != "":
				out.append([h, u])
	return out


func test_every_card_word_has_its_own_english() -> void:
	var po := load(CARD_PO) as Translation
	Loc.apply(Loc.EN)
	var all := _words()
	assert_int(all.size()).is_greater(40)
	for row: Array in all:
		var u: UpgradeDef = row[1]
		var own := String(po.get_message(u.word, Loc.CARD))
		if own == "":
			own = String(po.get_message(u.word))
		assert_str(own).override_failure_message("%s '%s': 패 글에 영어가 없다 (다른 화면의 번역을 빌려 쓴다)" % [u.id, u.word]).is_not_empty()
		assert_str(Loc.t(u.word, Loc.CARD)).override_failure_message(String(u.id)).is_equal(own)


## 넷째 장에서만 바뀌는 큰 말 (top_word): 앞 석 장은 word, 넷째 장만 top_word. 영어도 제 것이 있다.
func test_the_fourth_card_has_its_own_word() -> void:
	var n := 0
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for row: Array in _words():
			var u: UpgradeDef = row[1]
			if u.top_word == "":
				continue
			n += 1
			if lang == Loc.EN:
				assert_str(String((load(CARD_PO) as Translation).get_message(u.top_word))).override_failure_message(u.top_word).is_not_empty()
			var c: UpgradeCards = auto_free(UpgradeCards.new())
			c.size = Vector2(720, 1600)
			for have in SkillRows.TOP:
				c.open([u, u, u] as Array[UpgradeDef], false, {u.id: have})
				var big := PackedStringArray()
				for r in UpgradeCardLayout.rows(c, u, c.card_rect(0)):
					if r["role"] == UpgradeCardLayout.Role.NAME:
						big.append(r["text"])
				var want := u.top_word if have == SkillRows.TOP - 1 else u.word
				assert_str(" ".join(big)).override_failure_message("%s %d장 가진 때" % [u.id, have]).is_equal(Loc.t(want, Loc.CARD))
	assert_int(n).is_greater(0)


## 고른 뒤 떠오르는 글도 넷째 장만 제 글이고, 보통 난이도에서 모은 예열 글에도 그 글자들이 있다.
func test_the_fourth_card_says_the_same_after_the_pick() -> void:
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var u := hero.upgrade_pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.id == &"haeryong_deep")[0] as UpgradeDef
	for have in SkillRows.TOP:
		var sc: SealChoice = auto_free(SealChoice.new())
		var fx: RewardFx = auto_free(RewardFx.new())
		sc.reward_fx = fx
		add_child(fx)
		add_child(sc)
		sc.open([u, u, u] as Array[UpgradeDef], Vector2.ZERO, false, {u.id: have})
		sc.pick(0)
		assert_int(fx._fx.size()).is_equal(1)
		assert_str(String(fx._fx[0]["sub"])).override_failure_message("%d장 가진 때" % have).is_equal(u.top_description if have == SkillRows.TOP - 1 else u.description)
	var was := SkillGrowthData.mode
	SkillGrowthData.mode = 0
	var warm := ""
	for t: Array in UpgradeCardWarm.texts(hero, 720.0):
		if t[0] == UiStyle.TITLE_FONT and int(t[3]) == 6:
			warm += String(t[1])
	SkillGrowthData.mode = was
	for ch in u.top_word.replace(" ", ""):
		assert_bool(warm.contains(ch)).override_failure_message("예열에 없는 글자 " + ch).is_true()


func test_card_words_and_titles_keep_apart() -> void:
	Loc.apply(Loc.EN)
	assert_str(Loc.t("한 번 더", Loc.CARD)).is_equal("Once more")
	assert_str(Loc.t("한 번 더")).is_equal("Faster Still")
	for row: Array in _words():
		for t in TitleList.get_default().titles:
			if t.title == (row[1] as UpgradeDef).word:
				assert_str(Loc.t(t.title)).override_failure_message("칭호와 패가 같은 영어: %s" % t.title).is_not_equal(Loc.t(t.title, Loc.CARD))
	Loc.apply(Loc.KO)
	assert_str(Loc.t("한 번 더", Loc.CARD)).is_equal("한 번 더")


## 패가 실제로 그리는 큰 말 (한 장째): 한글이 남지 않고 두 줄 안이다.
func test_cards_draw_the_card_english() -> void:
	Loc.apply(Loc.EN)
	var hangul := RegEx.create_from_string("[가-힣]")
	for row: Array in _words():
		var u: UpgradeDef = row[1]
		if FormPairArt.special(u):  # 변형·짝패는 큰 말 대신 이름과 한 줄을 그린다 (test_form_pair_cards)
			continue
		var b := RunBuild.new()
		b.own = false
		b.hero = (load("res://data/heroes/%s.tres" % row[0]) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		var c: UpgradeCards = auto_free(UpgradeCards.new())
		c.size = Vector2(720, 1600)
		c.build = b
		var pick: Array[UpgradeDef] = [u, u, u]
		c.open(pick, false, {})
		var skill := PackedStringArray()
		var big := PackedStringArray()
		for r in UpgradeCardLayout.rows(c, u, c.card_rect(0)):
			if r["role"] == UpgradeCardLayout.Role.NAME:
				big.append(r["text"])
			elif r["role"] == UpgradeCardLayout.Role.SKILL:
				skill.append(r["text"])
		print("[card-word] %s | %s | %s | %s | %s" % [row[0], u.id, " ".join(skill), u.word, " / ".join(big)])
		assert_int(big.size()).override_failure_message(String(u.id)).is_between(1, 2)
		assert_str(" ".join(big)).override_failure_message(String(u.id)).is_equal(Loc.t(u.word, Loc.CARD))
		assert_object(hangul.search(" ".join(big))).override_failure_message(String(u.id)).is_null()


## 고를 수 있는 패의 글에는 숫자가 없다: 큰 말·한 줄, 고른 뒤 떠오르는 첫 줄 (37). "+12%" 같은 셈은 화면에서 읽히지 않는다.
func test_no_figures_on_the_cards() -> void:
	var digits := RegEx.create_from_string("[0-9%]")
	var pool: Array = []  # 채움 패의 묶음을 그대로 늘리면 영웅 패가 안 들어간다 (갈래가 정해진 배열)
	pool.append_array((load("res://data/upgrades/filler_cards.tres") as FillerCards).cards)
	for h: String in HEROES:
		pool.append_array((load("res://data/heroes/%s.tres" % h) as HeroData).upgrade_pool.upgrades)
	var n := 0
	for u: UpgradeDef in pool:
		if u.weight <= 0.0:
			continue  # 옛 패: 손에 안 나온다
		n += 1
		for s: String in [u.word, u.line, u.top_word, u.description.split("\n")[0], u.top_description.split("\n")[0]]:
			assert_bool(digits.search(s) != null).override_failure_message("%s: %s" % [u.id, s]).is_false()
	assert_int(n).is_greater(30)
