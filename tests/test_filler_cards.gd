extends GdUnitTestSuite
## 기본 보상 패 (사용자 12-15 '나'): 강화 패가 모자라거나 바닥나면 채우는 네 영웅 공통 패 — 데이터 규칙, 채우기, 쓰기.

var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)


func _card(id: StringName) -> FillerCard:
	for c in FillerCards.get_default().cards:
		if c.id == id:
			return c
	return null


func test_data_two_or_three_in_run_cards_without_stat_growth() -> void:
	var cards := FillerCards.get_default().cards
	assert_int(cards.size()).is_between(2, 3)
	var ids := {}
	for c in cards:
		assert_object(c).is_not_null()
		assert_bool(ids.has(c.id)).is_false()  # id 겹치지 않음
		ids[c.id] = true
		assert_bool(c.mods.is_empty()).is_true()  # 능력치를 올리지 않는다 (판 안에서 쓰고 끝)
		assert_int(c.max_stacks).is_equal(1)  # 단계 글 없음
		assert_str(String(c.branch)).is_empty()  # 네 영웅 공통, 갈래 없음
		assert_object(c.icon).is_not_null()  # 붓 그림 아이콘
		assert_str(c.title).is_not_empty()
		assert_bool(c.heal_ratio > 0.0 or c.guard_extra > 0).is_true()
		assert_int(c.amount()).is_greater(0)
		assert_object(RegEx.create_from_string("[0-9%]").search(c.description)).is_null()  # 화면 글에 숫자를 쓰지 않는다 (37)
	for hero in [preload("res://data/heroes/yi_sun_sin.tres"), preload("res://data/heroes/gwanggaeto.tres"),
			preload("res://data/heroes/sejong.tres"), preload("res://data/heroes/shin_saimdang.tres")]:
		for u in hero.upgrade_pool.upgrades + (hero.major_pool.upgrades if hero.major_pool else []):
			assert_bool(ids.has(u.id)).override_failure_message("기본 보상 id가 강화 패와 겹침: %s" % u.id).is_false()


func test_top_up_fills_only_missing_slots() -> void:
	var real: UpgradeDef = preload("res://data/heroes/yi_sun_sin.tres").upgrade_pool.upgrades[0]
	var three: Array[UpgradeDef] = [real, real, real]
	assert_int(FillerCards.top_up(three, 3).size()).is_equal(3)
	assert_bool(FillerCards.top_up(three, 3).any(func(u: UpgradeDef) -> bool: return u is FillerCard)).is_false()
	var one: Array[UpgradeDef] = [real]
	var got := FillerCards.top_up(one, 3)
	assert_int(got.size()).is_equal(3)
	assert_object(got[0]).is_same(real)  # 진짜 패가 앞
	assert_int(one.size()).is_equal(1)  # 받은 배열은 그대로
	var none: Array[UpgradeDef] = []
	var all := FillerCards.top_up(none, 3)
	assert_int(all.size()).is_equal(FillerCards.get_default().cards.size())
	assert_object(all[0]).is_not_same(all[1])  # 같은 패 두 번 없음


func test_heal_card_restores_part_of_max_hp() -> void:
	var c := _card(&"filler_heal")
	assert_object(c).is_not_null()
	player.health.max = 100
	player.health.current = 40
	assert_bool(c.use(player)).is_true()
	assert_int(player.health.current).is_equal(40 + roundi(100 * c.heal_ratio))
	player.health.current = 95
	c.use(player)
	assert_int(player.health.current).is_equal(100)  # 최대를 넘지 않음


func test_guard_card_adds_blocks_until_the_next_breather() -> void:
	var c := _card(&"filler_guard")
	assert_object(c).is_not_null()
	var g := PlayerGuard.attach(player)
	assert_int(g.cap()).is_equal(0)  # 영웅 데이터 없음: 원래 막기 0
	assert_bool(g.consume()).is_false()
	assert_bool(c.use(player)).is_true()
	assert_int(g.bonus).is_equal(c.guard_extra)
	for i in c.guard_extra:
		assert_bool(g.consume()).is_true()  # 덧막기가 막는다
	assert_bool(g.consume()).is_false()
	c.use(player)
	g.refill()  # 숨 고르기: 덧막기는 사라진다 (판 밖은 물론 다음 물결로도 안 넘어감)
	assert_int(g.bonus).is_equal(0)



func test_top_up_order_is_shuffled_by_rng_and_still_complete() -> void:
	var real: UpgradeDef = preload("res://data/heroes/yi_sun_sin.tres").upgrade_pool.upgrades[0]
	var seen := {}
	for s in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var two: Array[UpgradeDef] = [real, real]
		var got := FillerCards.top_up(two, 3, rng)
		assert_int(got.size()).is_equal(3)
		seen[got[2].id] = true
	assert_int(seen.size()).is_equal(FillerCards.get_default().cards.size())  # 한 자리만 빌 때도 둘 다 뜬다


func test_guard_breakers_see_bonus_blocks() -> void:
	var g := PlayerGuard.attach(player)
	assert_int(g.remaining()).is_equal(0)
	PlayerGuard.add_bonus(player, 2)
	assert_int(g.remaining()).is_equal(2)  # GrowthCounters 잔매가 보는 값


func test_band_word_fits_the_card_not_the_default() -> void:
	var d := UpgradeReadout.data()
	for c in FillerCards.get_default().cards:
		var k := UpgradeReadout.kind(c)
		assert_str(String(k)).is_not_equal(String(d.default_kind))  # '세게'가 아님
		assert_str(d.word(k)).is_not_empty()
		assert_str(Loc.t(d.word(k))).is_not_empty()
	assert_str(d.word(UpgradeReadout.kind(_card(&"filler_heal")))).is_equal("회복")
	assert_str(d.word(UpgradeReadout.kind(_card(&"filler_guard")))).is_equal("막기")
