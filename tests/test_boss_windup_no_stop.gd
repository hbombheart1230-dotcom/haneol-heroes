extends GdUnitTestSuite
## 우두머리 예고 중엔 안 멈춤 (사용자 2026-12-01, build/plan/boss_cc_benchmark.md 안 1):
## 우두머리·중간 우두머리가 예고 중이면 맞아도 개별 멈춤·칼 물기·기절이 예고 시간을 멈추지 않고 떨림만. 예고 밖·잡몹은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/boss_general.tres")
const MID := preload("res://data/enemies/elite_warrior.tres")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")


func after_test() -> void:
	BossBreak.DATA.set("enabled", true)
	Enemy.ai_data().boss_windup_keeps_going = true  # 도중에 멈춘 시험이 공용 자원을 꺼 둔 채 두지 않게
	Feedback.instance = null
	GameTime.reset()
	EnemyAttack.active_windups = 0


func _enemy(data: EnemyData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func _windup(e: Enemy) -> void:
	e.attack.state = EnemyAttack.State.WINDUP


func test_switch_is_data_and_on() -> void:
	var ai := Enemy.ai_data()
	assert_bool(ai.boss_windup_keeps_going).is_true()
	assert_float(ai.boss_windup_stun_keep).is_equal(0.0)
	assert_float(ai.boss_freeze_scale).is_equal(0.0)
	assert_float(ai.mid_freeze_scale).is_equal(0.5)


func test_boss_in_windup_shakes_but_does_not_freeze_or_stun() -> void:
	for d in [BOSS, MID]:
		var e := _enemy(d)
		assert_object(e.attack).is_not_null()
		_windup(e)
		assert_bool(EnemyHalt.keeps_going(e)).is_true()
		e.freeze(0.08)
		assert_bool(e.is_frozen()).override_failure_message(d.resource_path).is_false()
		assert_float(e._shake_left).is_equal_approx(0.08, 0.001)  # 떨림은 남는다 (손맛)
		e.bite(0.12, 3.0)
		assert_bool(e.is_frozen()).is_false()
		assert_float(e._bite_px).is_equal(0.0)
		e.stun(2.0)
		assert_bool(e.is_stunned()).is_false()
		assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 예고는 그대로


func test_boss_outside_windup_shakes_and_stuns_short() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var e := _enemy(BOSS)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
	assert_bool(EnemyHalt.keeps_going(e)).is_false()
	e.freeze(0.08)
	assert_bool(e.is_frozen()).is_false()  # 우두머리는 예고 밖도 멈춤 0, 떨림만
	assert_float(e._shake_left).is_equal_approx(0.08, 0.001)
	e.stun(1.0)
	assert_bool(e.is_stunned()).is_true()  # 기절은 boss_cc_scale로 짧게 걸림
	var m := _enemy(MID)
	m.freeze(0.08)
	assert_bool(m.is_frozen()).is_true()  # 중간 우두머리는 예고 밖에서 짧게 멈춤


func test_trash_in_windup_unchanged() -> void:
	var e := _enemy(SOLDIER)
	_windup(e)
	assert_bool(EnemyHalt.keeps_going(e)).is_false()
	e.freeze(0.05)
	assert_bool(e.is_frozen()).is_true()


func test_windup_timer_runs_while_hit() -> void:
	var e := _enemy(BOSS)
	_windup(e)
	e.attack._timer = 1.0
	e.freeze(0.08)
	e.stun(1.0)
	var before := e._shake_left
	e._physics_process(1.0 / 60.0)  # 멈춤·기절이 없으니 이 프레임이 그대로 흐른다
	assert_float(e._shake_left).is_less(before)
	assert_bool(e.is_frozen()).is_false()
	assert_float(e.attack.windup_left()).is_less(1.0)  # 예고가 실제로 나아갔다


func test_switch_off_restores_old_halt() -> void:
	var ai := Enemy.ai_data()
	ai.boss_windup_keeps_going = false
	var e := _enemy(MID)
	_windup(e)
	e.freeze(0.08)
	assert_bool(e.is_frozen()).is_true()
	ai.boss_windup_keeps_going = true


## 예고 밖 멈춤: 우두머리 0 (떨림만), 중간 우두머리 mid_freeze_scale배, 잡몹은 그대로.
func test_boss_freeze_is_shorter_outside_windup() -> void:
	var b := _enemy(BOSS)
	b.freeze(0.08)
	assert_float(b._freeze_left).is_equal(0.0)
	var e := _enemy(MID)
	e.freeze(0.08)
	assert_float(e._freeze_left).is_equal_approx(0.04, 0.0001)
	var t := _enemy(SOLDIER)
	t.freeze(0.08)
	assert_float(t._freeze_left).is_equal_approx(0.08, 0.0001)
