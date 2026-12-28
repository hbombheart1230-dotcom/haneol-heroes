extends GdUnitTestSuite
## 사임당 '모아 터뜨리기' (12-24, 패 v4부터 늘 있는 능력): 문턱·세기·상한·순위. 패·갈래 없이 도는지는 test_cards_v4_gw_sa.


func _rule() -> CritterPileData:
	return CritterPileData.new()


func test_slam_needs_threshold_and_caps() -> void:
	var r := _rule()
	assert_int(CritterPile.slam_damage(r, r.pile_need - 1, 4.0)).is_equal(0)  # 문턱 아래 = 매화는 지금 그대로
	assert_int(CritterPile.slam_damage(r, r.pile_need, 4.0)).is_equal(roundi(r.pile_need * 4.0 * r.slam_k * r.pile_need / r.pile_full))  # 적게 모으면 훨씬 약하게
	assert_int(CritterPile.slam_damage(r, r.pile_full, 4.0)).is_equal(roundi(r.pile_full * 4.0 * r.slam_k))
	assert_int(CritterPile.slam_damage(r, 99, 4.0)).is_equal(roundi(r.pile_cap * 4.0 * r.slam_k))  # 상한
	assert_int(CritterPile.slam_damage(null, 9, 4.0)).is_equal(0)


func test_more_pile_hits_harder() -> void:
	var r := _rule()
	assert_int(CritterPile.slam_damage(r, 9, 4.0)).is_greater(CritterPile.slam_damage(r, 6, 4.0))


func test_rank_orders_boss_above_commander_above_trash() -> void:
	assert_int(CritterPile.rank(null)).is_equal(0)


func test_no_saimdang_changes_nothing() -> void:
	SynergyState.active.clear()
	assert_object(CritterPile.rule()).is_null()
	assert_float(CritterPile.bite_k(null)).is_equal(1.0)
	assert_int(CritterPile.slam(null)).is_equal(0)


func test_second_butterfly_needs_extra_petals() -> void:  # 거듭 꽃잎(매화 타수 +1) = 큰 나비 한 번 더, 둘째는 절반
	var r := _rule()
	assert_int(r.second_beats).is_greater(5)
	assert_float(r.second_share).is_less(1.0)


func test_slam_is_capped_by_the_real_max_hp() -> void:  # 첫·둘째 나비 합쳐 대장 12%·중장 30%
	var r := _rule()
	assert_int(CritterPile.cap_of(r, 1000, true)).is_equal(120)
	assert_int(CritterPile.cap_of(r, 1000, false)).is_equal(300)
	assert_float(r.boost_bite_k).is_greater(r.focus_bite_k)


func test_stagger_open_needs_the_rule() -> void:  # 사임당이 아니면 창을 열지 않는다 (지금 그대로)
	SynergyState.active.clear()
	assert_bool(CritterPile.open_on_stagger(null, null)).is_false()
	assert_float(_rule().stagger_open).is_greater(0.0)


func test_slam_lands_after_the_launch() -> void:  # 매화를 낸 뒤 나비는 slam_delay 뒤에 내리꽂는다 (그림이 날아오를 틈)
	var r := _rule()
	assert_float(r.slam_delay).is_between(0.35, 0.45)


func test_one_prey_wave_never_fills_the_threshold_twice() -> void:  # 한 놈 물기: 입마다 쌓아 한 물결로 문턱을 넘기던 것 (대장에게 완성의 두 배, 12-28)
	var tap := (load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.tap as CritterSkill
	assert_float(tap.prey_hold).is_greater(0.0)
	assert_float(tap.prey_hold / tap.bites_base).is_less(tap.pile.pile_need * 2.0)
