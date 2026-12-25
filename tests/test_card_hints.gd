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
	_set_skill(b, &"tap", 7, 99)  # 7장(끝 단계): 더 열릴 단계가 없다. 문턱이 1·3·5·7이라 그 아래에서는 늘 이 패나 다음 한 장이 문턱이다
	assert_str(UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 1)).is_empty()
	assert_str(UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"swift"), b, 1)).is_empty()


func test_merged_pick_stops_at_the_cap_like_the_game() -> void:
	var b := _build()
	var old := SkillGrowthData.mode
	SkillGrowthData.mode = 0  # 보통: 한 기술 6장까지 (7장째 4단계 문턱은 안 나옴)
	_set_skill(b, &"tap", 4, 4)
	# 세 단계를 한 번에 골라도 게임은 6장째에서 멈춘다 (3단계), 4단계 약속은 하지 않는다
	var line := UpgradeCardHints.growth_line(_card(b.hero.upgrade_pool, &"haeryong_wide"), b, 3)
	SkillGrowthData.mode = old
	assert_str(line).contains(Loc.t("기술 %d단계") % 3)
	assert_str(line).not_contains(Loc.t("기술 %d단계") % 4)
