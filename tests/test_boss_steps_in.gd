extends GdUnitTestSuite
## 거리 두는 우두머리가 고른 공격이 안 닿으면 칠 때만 다가선다 (EnemySteer.steps_in, fix/sejong-boss-stall-1213).
## 세종 vs 4군 6진 이만주 씨앗 11: 근접 공격(220)을 고른 채 거리 유지(340)와 화면 끝 멈춤에 걸려 18초 안 침.


func _boss(pref: float, trig: float, boss := true) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	var d := EnemyData.new()
	d.is_boss = boss
	d.preferred_range = pref
	e.data = d
	var ad := EnemyAttackData.new()
	ad.trigger_range = trig
	e.attack = EnemyAttack.new(ad)
	return e


func test_ready_melee_out_of_reach_steps_in() -> void:
	assert_bool(EnemySteer.steps_in(_boss(340.0, 220.0), 275.0)).is_true()


func test_in_reach_or_resting_keeps_distance() -> void:
	assert_bool(EnemySteer.steps_in(_boss(340.0, 220.0), 200.0)).is_false()  # 이미 닿음: 칠 수 있다
	var e := _boss(340.0, 220.0)
	e.attack.hold(1.0)
	assert_bool(EnemySteer.steps_in(e, 275.0)).is_false()  # 쉬는 동안은 거리 두기 그대로


func test_ranged_attack_and_non_boss_unchanged() -> void:
	assert_bool(EnemySteer.steps_in(_boss(340.0, 600.0), 275.0)).is_false()  # 활처럼 그 거리에서 닿는 공격
	assert_bool(EnemySteer.steps_in(_boss(320.0, 200.0, false), 275.0)).is_false()  # 졸병·정예는 그대로 (좁게)
