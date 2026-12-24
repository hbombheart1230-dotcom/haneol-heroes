extends GdUnitTestSuite
## 기술 모습 단계 (패 v4, 12-24): 경지로 저절로 오르는 것 없음. 그 기술 패 1·3·6·7장 = 1·2·3·4단계 (큰 변형도 1장으로 셈).
## 문턱은 데이터 skill_growth.tres.

const HERO := "res://data/heroes/yi_sun_sin.tres"


func before_test() -> void:
	SkillGrowthData.mode = -1  # 난이도 상한 없이 (앞 시험이 판을 돌려 보통을 남겼을 수 있음)


func after_test() -> void:
	SkillGrowthData.top_open = false


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.hero = (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).duplicate_deep(
		Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _card(b: RunBuild, id: StringName) -> UpgradeDef:
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == id:
			return u
	for u in b.hero.major_pool.upgrades:
		if u.id == id:
			return u
	return null


func test_gate_data() -> void:
	var g := SkillGrowthData.get_default()
	assert_array(Array(g.card_gate)).is_equal([0, 1, 3, 6, 7])
	assert_array(Array(g.stage_from)).is_equal([0, 1, 3, 6, 7])
	assert_bool(g.count_major_cards).is_true()
	assert_int(g.gated(20, 0)).is_equal(0)  # 패 없이: 0단계
	assert_int(g.gated(20, 1)).is_equal(g.stage_from[2] - 1)  # 1장: 1단계 끝까지
	assert_int(g.gated(20, 3)).is_equal(g.stage_from[3] - 1)  # 3장: 2단계 끝까지
	assert_int(g.gated(20, 6)).is_equal(g.stage_from[4] - 1)  # 6장: 3단계 끝까지
	assert_int(g.gated(20, 7)).is_equal(20)  # 7장: 막지 않음


func test_level_ups_alone_do_not_raise_any_skill() -> void:
	var b := _build()
	var g := SkillGrowthData.get_default()
	b.set_level_vfx(12)  # 경지 오름만으로 쌓인 값 (패 v4: 실제로는 vfx_every 0이라 0)
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var sk := b.hero.kit.get(slot) as SkillDef
		assert_int(g.stage_of(sk.vfx_level)).override_failure_message(String(slot)).is_equal(0)


func test_cards_open_stages_one_three_six_seven() -> void:
	var b := _build()
	var g := SkillGrowthData.get_default()
	var tap := b.hero.kit.tap
	var wide := _card(b, &"haeryong_wide")
	var deep := _card(b, &"haeryong_deep")
	b.apply(wide)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(1)
	b.apply(wide)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(1)
	b.apply(deep)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(2)  # 3장
	assert_int(g.stage_of(b.hero.kit.dash.vfx_level)).is_equal(0)  # 다른 기술은 그대로
	b.apply(deep)
	b.apply(wide)
	b.apply(deep)
	assert_int(RunBuild.cards_of(tap)).is_equal(6)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(3)  # 6장
	b.apply(_card(b, &"major_whirl"))
	assert_int(RunBuild.cards_of(tap)).is_equal(7)  # 큰 변형도 1장
	assert_int(g.stage_of(tap.vfx_level)).is_equal(4)  # 7장: 맨 위


func test_readout_shows_gated_size() -> void:
	# 패 글의 "범위 +%"도 문턱을 따른다: 한 장도 없을 때 첫 장은 0 → 1단계로 크기도 오른다.
	var b := _build()
	var g := SkillGrowthData.get_default()
	var lv := UpgradeReadout._levels(_card(b, &"pado_more"), b.hero.kit.dash, 1)
	assert_int(g.stage_of(lv.y)).is_equal(1)
