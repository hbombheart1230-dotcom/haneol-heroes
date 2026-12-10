extends GdUnitTestSuite
## 대장 접촉 피해는 돌진·공격 중에만 (ContactRule, EnemyData.contact_only_attacking, 사용자 2026-12-01 안 나').

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAINS := ["waegun_captain", "jurchen_elite_captain", "elite_warrior_captain", "cc_mantis_captain"]


func _foe(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_captains_touch_only_while_attacking() -> void:
	for id in CAPTAINS:
		var e := _foe(id)
		assert_bool(e.data.contact_only_attacking).override_failure_message(id).is_true()
		assert_int(e.contact_damage).override_failure_message(id).is_greater(0)
		if e.attack:
			e.attack.state = EnemyAttack.State.READY
		assert_int(ContactRule.damage(e)).override_failure_message(id + " 걸어서 닿음").is_equal(0)
		if e.attack:
			e.attack.state = EnemyAttack.State.WINDUP
			assert_int(ContactRule.damage(e)).override_failure_message(id + " 공격 중").is_equal(e.contact_damage)
			e.attack.state = EnemyAttack.State.READY


func test_others_unchanged() -> void:
	var e := _foe("waegun_soldier")
	assert_bool(e.data.contact_only_attacking).is_false()
	assert_int(ContactRule.damage(e)).is_equal(e.contact_damage)
