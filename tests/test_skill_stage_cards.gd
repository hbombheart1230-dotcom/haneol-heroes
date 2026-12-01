extends GdUnitTestSuite
## 기술 모습 단계: 경지 오름만으로는 2단계(금빛 고리, 1.0배)까지, 3단계(1.3배·컷인)는 그 기술 패 2장,
## 4단계(1.45배)는 4장 + 경지 15 (사용자 '다', 2026-12-01). 문턱은 데이터 skill_growth.tres card_gate.

const HERO := "res://data/heroes/yi_sun_sin.tres"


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
	return null


func test_gate_data() -> void:
	var g := SkillGrowthData.get_default()
	assert_array(Array(g.card_gate)).is_equal([0, 0, 0, 2, 4])
	assert_int(g.gated(20, 0)).is_equal(g.stage_from[3] - 1)  # 패 없이: 2단계 끝까지
	assert_int(g.gated(20, 2)).is_equal(g.stage_from[4] - 1)  # 2장: 3단계 끝까지
	assert_int(g.gated(20, 4)).is_equal(20)  # 4장: 막지 않음 (4단계는 top_open도 봄)
	assert_int(g.gated(2, 0)).is_equal(2)  # 아래 값은 그대로


func test_level_ups_alone_stop_at_stage_two() -> void:
	var b := _build()
	var g := SkillGrowthData.get_default()
	SkillGrowthData.top_open = true  # 경지 15를 넘겨도
	b.set_level_vfx(12)  # 경지 오름만으로 쌓인 값 (경지 24 어림)
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var sk := b.hero.kit.get(slot) as SkillDef
		assert_int(g.stage_of(sk.vfx_level)).override_failure_message(String(slot)).is_equal(2)
		assert_float(g.size_at(sk.vfx_level)).is_equal_approx(1.0, 0.001)
	assert_bool(g.on_cast(b.hero.kit.tap)).is_false()  # 컷인(3단계)도 없음


func test_two_cards_open_stage_three_four_open_stage_four_with_level_15() -> void:
	var b := _build()
	var g := SkillGrowthData.get_default()
	b.set_level_vfx(6)
	var tap := b.hero.kit.tap
	var wide := _card(b, &"haeryong_wide")
	b.apply(wide)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(2)  # 1장: 아직 2단계
	b.apply(wide)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(3)  # 2장: 3단계 (1.3배)
	assert_int(g.stage_of(b.hero.kit.dash.vfx_level)).is_equal(2)  # 다른 기술은 그대로
	b.apply(_card(b, &"haeryong_deep"))
	b.apply(_card(b, &"haeryong_finish"))
	assert_int(RunBuild.cards_of(tap)).is_equal(4)
	assert_int(g.stage_of(tap.vfx_level)).is_equal(3)  # 4장이어도 경지 15 전이면 3단계
	SkillGrowthData.top_open = true
	assert_int(g.stage_of(tap.vfx_level)).is_equal(4)  # 경지 15: 4단계


func test_readout_shows_gated_size() -> void:
	# 패 글의 "범위 +%"도 문턱을 따른다: 1장째(아직 2단계)는 모습 단계로 커지지 않는다.
	var b := _build()
	var g := SkillGrowthData.get_default()
	b.set_level_vfx(6)
	var lv := UpgradeReadout._levels(_card(b, &"pado_more"), b.hero.kit.dash, 1)
	assert_int(g.stage_of(lv.y)).is_equal(2)
