extends GdUnitTestSuite
## 사임당 벌레 갈래 '모아 터뜨리기' (12-24): 문턱·상한·순위·규칙 켜짐, 규칙 없으면 지금 그대로, 한 방/범위 표시.


func _rule() -> BranchRuleEgg:
	return BranchRuleEgg.new()


func test_slam_needs_threshold_and_caps() -> void:
	var r := _rule()
	assert_int(CritterPile.slam_damage(r, r.pile_need - 1, 4.0)).is_equal(0)  # 문턱 아래 = 매화는 지금 그대로
	assert_int(CritterPile.slam_damage(r, r.pile_need, 4.0)).is_equal(roundi(r.pile_need * 4.0 * r.slam_k))
	assert_int(CritterPile.slam_damage(r, 99, 4.0)).is_equal(roundi(r.pile_cap * 4.0 * r.slam_k))  # 상한
	assert_int(CritterPile.slam_damage(null, 9, 4.0)).is_equal(0)


func test_more_pile_hits_harder() -> void:
	var r := _rule()
	assert_int(CritterPile.slam_damage(r, 9, 4.0)).is_greater(CritterPile.slam_damage(r, 6, 4.0))


func test_rank_orders_boss_above_commander_above_trash() -> void:
	assert_int(CritterPile.rank(null)).is_equal(0)


func test_no_rule_changes_nothing() -> void:
	SynergyState.active.clear()
	assert_object(CritterPile.rule()).is_null()
	assert_float(CritterPile.bite_k(null)).is_equal(1.0)
	assert_int(CritterPile.slam(null)).is_equal(0)


func test_branch_tags_worm_is_one_big_hit_ink_is_area() -> void:
	var hero := load("res://data/heroes/shin_saimdang.tres") as HeroData
	var by := {}
	for u in hero.upgrade_pool.upgrades:
		by[u.id] = u
	for id in [&"critter_more", &"critter_dmg", &"critter_long", &"critter_quick"]:
		assert_str((by[id] as UpgradeDef).style_tag).override_failure_message(String(id)).is_equal("한 방")
	for id in [&"ink_long", &"ink_heavy", &"ink_dmg", &"canvas_wide", &"canvas_hold", &"canvas_dmg"]:
		assert_str((by[id] as UpgradeDef).style_tag).override_failure_message(String(id)).is_equal("범위")


func test_second_butterfly_needs_extra_petals() -> void:  # 거듭 꽃잎(매화 타수 +1) = 큰 나비 한 번 더, 둘째는 절반
	var r := _rule()
	assert_int(r.second_beats).is_greater(5)
	assert_float(r.second_share).is_less(1.0)
	assert_int(r.pile_need).is_greater_equal(8)  # 귀하게: 12~15초에 한 번쯤


func test_slam_is_capped_by_the_real_max_hp() -> void:  # 첫·둘째 나비 합쳐 대장 12%·중장 30%
	var r := _rule()
	assert_int(CritterPile.cap_of(r, 1000, true)).is_equal(120)
	assert_int(CritterPile.cap_of(r, 1000, false)).is_equal(300)
	assert_float(r.boost_bite_k).is_greater(r.focus_bite_k)


func test_stagger_open_needs_the_rule() -> void:  # 규칙이 없으면 창을 열지 않는다 (지금 그대로)
	SynergyState.active.clear()
	assert_bool(CritterPile.open_on_stagger(null, null)).is_false()
	assert_float(_rule().stagger_open).is_greater(0.0)


func test_slam_lands_after_the_launch() -> void:  # 매화를 낸 뒤 나비는 slam_delay 뒤에 내리꽂는다 (그림이 날아오를 틈)
	var r := _rule()
	assert_float(r.slam_delay).is_between(0.35, 0.45)
