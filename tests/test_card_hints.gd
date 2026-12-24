extends GdUnitTestSuite
## 고르기 전 미리 보기 (사용자 12-08 카드 개편 '나', 조각 2): 기술 단계 문턱·짝 반쪽·큰 변형 숫자.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _card(pool: UpgradePool, id: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u.id == id:
			return u
	return null


func _set_skill(b: RunBuild, slot: StringName, cards: int, raw: int) -> SkillDef:
	var sk := b.hero.kit.get(slot) as SkillDef
	sk.set_meta(&"cards", cards)
	sk.set_meta(&"raw_vfx", raw)
	sk.vfx_level = SkillGrowthData.get_default().gated(raw, cards)
	return sk


func test_card_that_opens_stage_three_says_so() -> void:
	var b := _build()
	_set_skill(b, &"tap", 2, 2)  # 패 v4: 세 장째가 2단계를 연다
	var line := UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 1)
	assert_str(line).contains(Loc.t("기술 %d단계") % 2)
	assert_str(line).not_contains(Loc.t("1장 더면 "))


func test_one_card_short_says_one_more() -> void:
	var b := _build()
	_set_skill(b, &"tap", 1, 1)
	var line := UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 1)
	assert_str(line).starts_with(Loc.t("1장 더면 "))
	assert_str(line).contains(Loc.t("기술 %d단계") % 2)


func test_no_line_when_far_or_not_a_skill() -> void:
	var b := _build()
	_set_skill(b, &"tap", 3, 3)  # 3장 → 다음 4·5장은 단계가 안 오른다
	assert_str(UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 1)).is_empty()
	assert_str(UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"swift"), b, 1)).is_empty()


func test_pair_half_shows_until_partner_is_held() -> void:
	var b := _build()
	var pool := b.hero.upgrade_pool
	var syn: SynergyDef = null
	for s in pool.synergies:
		if s and s.open() and s.needs.size() == 2:
			syn = s
			break
	assert_object(syn).is_not_null()
	var u := _card(pool, syn.needs[0])
	assert_str(UpgradeCardHints.pair_half_line(u, pool, {})).contains(Loc.t(syn.title))
	var held := {syn.needs[1]: 1}
	assert_str(UpgradeCardHints.pair_half_line(u, pool, held)).is_empty()  # 이제 짝이 맞는 패 (패 아래 "짝: …")


func test_major_cards_get_a_number_line() -> void:
	for u in YI.major_pool.upgrades:
		if u.mods.is_empty():
			continue  # 짝으로 켜는 변형(물살)은 숫자 대신 설명
		assert_int(UpgradeCardHints.major_numbers(u).size()).override_failure_message(String(u.id)).is_greater(0)
	var whirl: UpgradeDef = null
	for u in YI.major_pool.upgrades:
		if u.id == &"major_whirl":
			whirl = u
	assert_str(UpgradeCardHints.major_numbers(whirl)[0]).is_equal(Loc.t("거듭 베기 %s초") % "2")


func test_times_property_reads_as_multiplier() -> void:
	var sa := load("res://data/heroes/shin_saimdang.tres") as HeroData
	var found := false
	for u in sa.major_pool.upgrades:
		for line in UpgradeCardHints.major_numbers(u):
			if line == Loc.t("피해 ×%s") % "2":
				found = true
	if not found:  # 패 v4: 그 변형이 바뀌었으면 어떤 배수 줄이든 ×로 읽혀야 한다
		for u in sa.major_pool.upgrades:
			for line in UpgradeCardHints.major_numbers(u):
				found = found or line.contains("×")
	assert_bool(found).is_true()


func test_merged_pick_stops_at_the_cap_like_the_game() -> void:
	var b := _build()
	var old := SkillGrowthData.mode
	SkillGrowthData.mode = 0  # 보통: 한 기술 6장까지 (7장째 4단계 문턱은 안 나옴)
	_set_skill(b, &"tap", 4, 3)
	# 세 단계를 한 번에 골라도 게임은 6장째에서 멈춘다 (3단계), 4단계 약속은 하지 않는다
	var line := UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 3)
	SkillGrowthData.mode = old
	assert_str(line).contains(Loc.t("기술 %d단계") % 3)
	assert_str(line).not_contains(Loc.t("기술 %d단계") % 4)


func test_every_major_card_of_every_hero_has_numbers() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		for u in h.major_pool.upgrades:
			if u.mods.is_empty():
				continue
			assert_int(UpgradeCardHints.major_numbers(u).size()).override_failure_message("%s %s" % [id, u.id]).is_greater(0)
