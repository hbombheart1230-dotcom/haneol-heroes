extends GdUnitTestSuite
## 해룡참 판정 크기 (12-23 사용자 "해룡참 완전 사기"): 모습 단계 배율이 판정에 걸리는 몫만 눌러 화면을 다 쓸지 않게.
## 기술의 growth_size (0.9/0.95/1.0/1.1/1.15)가 공통 size (0.75/0.88/1.0/1.3/1.45) 대신 판정에 곱해진다. 다른 기술은 그대로.

const G := preload("res://data/feel/skill_growth.tres")


func _tap() -> HaeryongSkill:
	return (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.tap as HaeryongSkill


func test_judge_size_uses_own_table() -> void:
	SkillGrowthData.mode = -1  # 앞 스위트가 남긴 난이도 상한(3단계)이면 5단계가 1.1로 재짐
	var d := _tap().duplicate() as HaeryongSkill
	var want := [0.9, 0.95, 1.0, 1.1, 1.15]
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


func test_stage3_reach_without_cards_is_224() -> void:
	var d := _tap().duplicate() as HaeryongSkill
	d.vfx_level = 6
	var c := G.scaled_def(d) as HaeryongSkill
	var reach := c.fan_reach()
	assert_float(reach).is_between(224.0, 330.0)  # 패 없이 3단계 = 224px (170 × 1.2 × 1.1)
	assert_float(reach).is_less(d.fan_reach() * 1.3)
