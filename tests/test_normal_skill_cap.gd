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
