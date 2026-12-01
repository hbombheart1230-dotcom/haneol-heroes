extends GdUnitTestSuite
## 무력화 업계 기준 (사용자 2026-12-01): 우두머리 기절 ×boss_cc_scale, 우두머리·중간 우두머리·정예는 거듭 걸리면 점점 짧게
## (CcResist, cc_dr_step·cc_dr_reset), 우두머리는 줄어든 몫이 휘청 게이지를 채움, 잡몹·느려짐은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/boss_general.tres")
const MID := preload("res://data/enemies/elite_warrior.tres")
const ELITE := preload("res://data/enemies/elite_warrior_captain.tres")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")

var _t := [0.0]


func before_test() -> void:
	EnemyAttack.clock = func() -> float: return _t[0]


func after_test() -> void:
	EnemyAttack.clock = Callable()
	Feedback.instance = null


func _enemy(data: EnemyData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_values_are_data() -> void:
	var ai := Enemy.ai_data()
	assert_float(ai.boss_cc_scale).is_equal(0.25)
	assert_float(ai.cc_dr_step).is_equal(0.5)
	assert_float(ai.cc_dr_reset).is_equal(4.0)
	assert_float(ai.boss_cc_to_poise).is_greater(0.0)


func test_chain_halves_then_resets() -> void:
	var ai := Enemy.ai_data()
	var r := CcResist.new()
	assert_float(r.take(10.0, ai)).is_equal(1.0)
	assert_float(r.take(11.0, ai)).is_equal(0.5)
	assert_float(r.take(14.5, ai)).is_equal(0.25)  # 마지막에서 4초 안
	assert_float(r.take(19.0, ai)).is_equal(1.0)  # 4초 넘게 쉼 → 처음으로


func test_boss_stun_short_then_shorter_and_fills_poise() -> void:
	var b := _enemy(BOSS)
	_t[0] = 5.0
	var g0 := b.poise.gauge
	b.stun(1.0)
	assert_float(b._stun_left).is_equal_approx(0.25, 0.0001)
	assert_float(b.poise.gauge).is_greater(g0)  # 줄어든 0.75초 몫이 게이지로
	b._stun_left = 0.0
	_t[0] = 6.0
	b.stun(1.0)
	assert_float(b._stun_left).is_equal_approx(0.125, 0.0001)
	b._stun_left = 0.0
	_t[0] = 20.0
	b.stun(1.0)
	assert_float(b._stun_left).is_equal_approx(0.25, 0.0001)


func test_mid_and_elite_stun_shrinks_soldier_unchanged() -> void:
	for d in [MID, ELITE]:
		var e := _enemy(d)
		_t[0] = 1.0
		e.stun(1.0)
		assert_float(e._stun_left).override_failure_message(d.resource_path).is_equal_approx(d.stun_scale, 0.0001)
		e._stun_left = 0.0
		_t[0] = 2.0
		e.stun(1.0)
		assert_float(e._stun_left).is_equal_approx(d.stun_scale * 0.5, 0.0001)
	var s := _enemy(SOLDIER)
	for i in 3:
		s._stun_left = 0.0
		_t[0] = 3.0 + i
		s.stun(1.0)
		assert_float(s._stun_left).is_equal_approx(SOLDIER.stun_scale, 0.0001)  # 잡몹은 거듭 걸려도 그대로


func test_slow_unchanged_for_boss() -> void:
	var b := _enemy(BOSS)
	b.slow(0.5, 2.0)
	assert_float(b._slow_left).is_equal_approx(2.0 * BOSS.stun_scale, 0.0001)


func test_hold_freezes_trash_and_stuns_boss_tier() -> void:
	var s := _enemy(SOLDIER)
	s.hold(0.4)
	assert_bool(s.is_frozen()).is_true()
	var b := _enemy(BOSS)
	_t[0] = 30.0
	b.hold(0.4)
	assert_bool(b.is_frozen()).is_false()
	assert_float(b._stun_left).is_equal_approx(0.1, 0.0001)


func test_boss_hit_freeze_is_zero_but_shakes() -> void:
	var b := _enemy(BOSS)
	b.freeze(0.08)
	assert_bool(b.is_frozen()).is_false()
	assert_float(b._shake_left).is_greater(0.0)
