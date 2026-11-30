extends GdUnitTestSuite
## 접촉 피해 규칙 (ContactRule, CombatFeelData.trash_contact_damage): 끄면 잡몹은 닿아도 0, 정예·우두머리급은 제 값.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _foe(path: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_switch_turns_trash_contact_off_but_keeps_captains() -> void:
	var feel := Feedback.feel_data()
	var keep := feel.trash_contact_damage
	var soldier := _foe("res://data/enemies/waegun_soldier.tres")
	var captain := _foe("res://data/enemies/waegun_captain.tres")
	feel.trash_contact_damage = true
	assert_int(ContactRule.damage(soldier)).is_equal(soldier.contact_damage)
	feel.trash_contact_damage = false
	assert_int(ContactRule.damage(soldier)).is_equal(0)
	assert_int(ContactRule.damage(captain)).is_equal(captain.contact_damage)
	assert_int(captain.contact_damage).is_greater(0)
	feel.trash_contact_damage = keep
