extends GdUnitTestSuite
## 보통은 기술 모습 3단계까지 (사용자 시험판 12: "보통에서 스킬 효과 끝까지 열지 말자 이전 버전까지만").
## 4단계는 어려움부터 (데이터 SkillGrowthData.max_stage_by_mode [3, 4, 4]). 4단계 문턱(4장째)에 닿는 패는 보통에 나오지 않는다.

## 갈래 잠금(UpgradeFormsData.lock_on, 12-13)은 잠긴 갈래 패의 기술당 패 상한을 푼다 — 여기 시험들은 잠금 끈 상한을 본다.
## 잠금 켠 경우는 test_locked_branch_lifts_card_count_but_stage_stays_three (+ test_yi_forms).

const HERO := "res://data/heroes/yi_sun_sin.tres"

var lock_keep := true


func before_test() -> void:
	lock_keep = UpgradeFormsData.get_default().lock_on
	UpgradeFormsData.get_default().lock_on = false


func after_test() -> void:
	SkillGrowthData.top_open = false
	SkillGrowthData.mode = -1
	UpgradeFormsData.get_default().lock_on = lock_keep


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


func test_data() -> void:
	assert_array(Array(SkillGrowthData.get_default().max_stage_by_mode)).is_equal([3, 4, 4])


func test_stage_cap_by_mode() -> void:
	var g := SkillGrowthData.get_default()
	SkillGrowthData.top_open = true  # 경지 15·많이 깬 영웅이어도
	SkillGrowthData.mode = 0
	assert_int(g.stage_of(99)).is_equal(3)
	assert_float(g.size_at(99)).is_equal_approx(g.size[3], 0.001)  # 판정 크기도 3단계
	SkillGrowthData.mode = 1
	assert_int(g.stage_of(99)).is_equal(4)
	SkillGrowthData.mode = 2
	assert_int(g.stage_of(99)).is_equal(4)
	SkillGrowthData.mode = -1  # 모름 (시험): 상한 없음
	assert_int(g.stage_of(99)).is_equal(4)


func test_card_blocked_only_on_normal() -> void:
	var g := SkillGrowthData.get_default()
	SkillGrowthData.mode = 0
	assert_bool(g.card_blocked(5, 1)).is_false()  # 6장째: 3단계 문 (보통도 됨, 패 v4 문턱 1·3·6·7)
	assert_bool(g.card_blocked(6, 1)).is_true()  # 7장째: 4단계 문
	assert_bool(g.card_blocked(5, 2)).is_true()  # 합친 고르기로 6→7장을 한 번에
	SkillGrowthData.mode = 1
	assert_bool(g.card_blocked(6, 1)).is_false()
	assert_bool(g.card_blocked(9, 3)).is_false()


func test_seventh_card_on_a_skill_is_held_back_on_normal() -> void:
	var b := _build()
	SkillGrowthData.mode = 0
	var wide := _card(b, &"haeryong_wide")
	var deep := _card(b, &"haeryong_deep")
	assert_bool(b.card_capped(wide, 1)).is_false()
	for i in 3:
		b.apply(wide)
		b.apply(deep)
	assert_int(RunBuild.cards_of(b.hero.kit.tap)).is_equal(6)
	var major: UpgradeDef = null
	for u in b.hero.major_pool.upgrades:
		if u.form_of == &"tap" and u.weight > 0.0:
			major = u
			break
	assert_object(major).is_not_null()
	assert_bool(b.card_capped(major, 1)).is_true()  # 평타 7장째(큰 변형 포함)는 보통에 안 나옴
	assert_bool(b.card_capped(_card(b, &"pado_more"), 1)).is_false()  # 다른 기술 패는 그대로 나온다
	SkillGrowthData.mode = 1
	assert_bool(b.card_capped(major, 1)).is_false()  # 어려움은 7장째도

func test_roll_fills_with_other_cards_on_normal() -> void:
	var b := _build()
	SkillGrowthData.mode = 0
	var wide := _card(b, &"haeryong_wide")
	for i in 3:
		b.apply(wide)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var got := b.hero.upgrade_pool.roll(rng, {}, 3, func(u: UpgradeDef) -> bool: return not b.card_capped(u, 1))
	assert_int(got.size()).is_equal(3)  # 빈 패 없이 3장
	for u in got:
		for m in u.mods:
			if b.target_of(m.target) == b.hero.kit.tap:  # 평타를 건드리는 것은 세지 않는 한 번뿐 패만
				assert_int(u.max_stacks).override_failure_message(String(u.id)).is_equal(1)


func test_merged_pick_stops_before_stage_four_gate() -> void:
	# 합친 고르기(여러 단계)는 패를 숨기지 않고, 7장째 문턱 앞에서 멈춘다.
	var b := _build()
	SkillGrowthData.mode = 0
	var wide := _card(b, &"haeryong_wide")
	var deep := _card(b, &"haeryong_deep")
	for i in 3:
		b.apply(wide)
	for i in 2:
		b.apply(deep)
	assert_bool(b.card_capped(deep, 1)).is_false()  # 6장째로 가는 패는 보통에도 나온다
	for i in 3:  # run_offers.on_upgrade_chosen과 같은 식
		if i > 0 and b.card_capped(deep, 1):
			break
		b.apply(deep)
	assert_int(RunBuild.cards_of(b.hero.kit.tap)).is_equal(6)
	assert_int(SkillGrowthData.get_default().stage_of(b.hero.kit.tap.vfx_level)).is_less_equal(3)
