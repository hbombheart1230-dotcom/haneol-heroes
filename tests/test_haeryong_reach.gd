extends GdUnitTestSuite
## 해룡참 판정 크기 (12-23 사용자 "해룡참 완전 사기"): 모습 단계 배율이 판정에 걸리는 몫만 눌러 화면을 다 쓸지 않게.
## 기술의 growth_size (30: 넓게 0~4장)가 공통 size (0.75/0.88/1.0/1.3/1.45) 대신 판정에 곱해진다. 다른 기술은 그대로.

const G := preload("res://data/feel/skill_growth.tres")


func _tap() -> HaeryongSkill:
	return (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.tap as HaeryongSkill


func test_judge_size_uses_own_table() -> void:
	SkillGrowthData.mode = -1  # 앞 스위트가 남긴 난이도 상한(3단계)이면 5단계가 1.1로 재짐
	var d := _tap().duplicate() as HaeryongSkill
	var want := _tap().growth_size
	for s in 5:
		d.vfx_level = G.stage_from[s]
		var top := SkillGrowthData.top_open
		SkillGrowthData.top_open = true
		assert_float(G.judge_size(d)).is_equal_approx(want[s], 0.001)
		SkillGrowthData.top_open = top


func test_other_skill_keeps_common_size() -> void:
	var d := (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.tap.duplicate() as SkillDef
	d.vfx_level = 6
	assert_float(G.judge_size(d)).is_equal_approx(G.size_at(6), 0.001)


func test_wide_opens_the_arc_and_keeps_the_reach() -> void:
	var d := _tap().duplicate() as HaeryongSkill
	d.vfx_level = SkillRows.pack(1, 3, 0)
	var c := G.scaled_def(d) as HaeryongSkill
	assert_float(c.fan_reach()).is_between(184.0, 212.0)  # 30: 길이는 거의 그대로, 넓게는 폭 (cone_deg)