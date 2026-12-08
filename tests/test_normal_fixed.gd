extends GdUnitTestSuite
## 보통은 고정 (사용자 결정, 메인 12-08): 보통에서는 장이 깊어도(똑똑함 단계 1~3) 우두머리·중간 우두머리 무작위 기술 뽑기가 0,
## 중간 우두머리 영리 성질도 0. 어려움·지옥은 똑똑함 단계 표 그대로. (큰 박자·레이드는 개성 장치라 보통에서도 켬 — 여기서 안 봄.)

const BOSSES := ["noryang_shimazu", "myeongnyang_kurushima", "mukpodo_squirrel", "silla_relief_chief"]


func test_normal_boss_draws_zero_at_every_smarts_level() -> void:
	for id in BOSSES:
		var b := load("res://data/enemies/%s.tres" % id) as EnemyData
		var pool := b.boss_feel.draw_pool if b.boss_feel else null
		if pool == null:
			continue
		for level in [0, 1, 2, 3]:
			assert_int(BossDraw.draws_on(pool, level, 0)).override_failure_message("%s 보통 단계 %d" % [id, level]).is_equal(0)
			assert_int(BossDraw.picks_of(BossDraw.apply(b, 7, -1, level, 0)).size()).override_failure_message(id).is_equal(0)
		assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(BossDraw.draws_for(pool, 3))  # 어려움은 표 그대로
		assert_int(BossDraw.draws_on(pool, 3, -1)).is_equal(BossDraw.draws_for(pool, 3))  # 옛 부름


func test_hard_still_draws_on_deep_chapter() -> void:
	var b := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	var pool := b.boss_feel.draw_pool
	var n := BossDraw.draws_for(pool, 4)
	assert_int(n).is_greater(0)
	assert_int(BossDraw.picks_of(BossDraw.apply(b, 7, -1, 4, 1)).size()).is_equal(n)


func test_mid_traits_off_on_normal() -> void:
	for level in [0, 1, 2, 3]:
		assert_int(MidBossTraits.level_on(level, 0)).is_equal(0)
		assert_object(MidBossTraits.for_level(MidBossTraits.level_on(level, 0))).is_null()
	assert_int(MidBossTraits.level_on(4, 1)).is_equal(4)
	assert_int(MidBossTraits.level_on(5, 2)).is_equal(5)
