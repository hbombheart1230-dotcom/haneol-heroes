extends GdUnitTestSuite
## 나비 한 방이 진짜 보스 체력의 몇 %인지 (12-24 메인 ①): 보스 자료 체력 × 영웅 배율 × 틀 배율 = 게임 판의 최대 체력 (난이도 단계 전). 읽기만, 값은 줄로 찍는다.

const BOSSES := ["waegun_commander", "noryang_shimazu", "tsushima_pirate_chief", "myeongnyang_kurushima", "jurchen_chieftain"]


func test_print_slam_share_on_real_bosses() -> void:
	var hero := load("res://data/heroes/shin_saimdang.tres") as HeroData
	var egg: BranchRuleEgg = null
	for br in hero.upgrade_pool.branches:
		if br and br.rule and br.rule.effect is BranchRuleEgg:
			egg = br.rule.effect as BranchRuleEgg
	assert_object(egg).is_not_null()
	for id in BOSSES:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var k := BossHpScale.mult(d, hero)
		var real := roundi(d.max_hp * k)
		var cap := CritterPile.cap_of(egg, real, true)
		print("[slam-hp] boss=%s base_hp=%d mult=%.3f real_max=%d cap_first=%d (%.0f%%) second_max=%d total_cap=%d" % [id, d.max_hp, k, real, cap, 100.0 * cap / real, mini(roundi(cap * egg.second_share), cap), cap])
		assert_int(cap).is_less_equal(roundi(real * 0.121))
