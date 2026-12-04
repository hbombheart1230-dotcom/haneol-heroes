extends GdUnitTestSuite
## 어두운 전장의 적 또렷하게 (EnemyClarity): 그 전장만 망령이 약해지고 색이 맑아진다. 1장은 그대로.

const NORYANG := preload("res://data/stages/noryang_1598.tres")
const HANSAN := preload("res://data/stages/hansan_1592.tres")
const ENEMY := preload("res://data/enemies/noryang_ashigaru.tres")


func after_test() -> void:
	EnemyLook.clarity = null


func test_only_the_dark_stage_has_it() -> void:
	assert_object(NORYANG.enemy_clarity).is_not_null()
	assert_object(HANSAN.enemy_clarity).is_null()


func test_material_is_clearer_with_it_and_unchanged_without() -> void:
	EnemyLook.clarity = null
	var plain := EnemyLook.material_for(ENEMY, null)
	assert_float((plain.get_shader_parameter("ghost_color") as Color).a).is_equal_approx(ENEMY.ghost_color.a, 0.001)
	assert_float(plain.get_shader_parameter("body_lift")).is_equal_approx(ENEMY.body_lift, 0.001)
	var c := NORYANG.enemy_clarity
	EnemyLook.clarity = c
	var clear := EnemyLook.material_for(ENEMY, null)
	assert_object(clear).is_not_same(plain)
	assert_float((clear.get_shader_parameter("ghost_color") as Color).a).is_equal_approx(ENEMY.ghost_color.a * c.ghost_scale, 0.001)
	assert_float(clear.get_shader_parameter("body_lift")).is_equal_approx(ENEMY.body_lift + c.lift_add, 0.001)
	assert_float(clear.get_shader_parameter("body_sat")).is_equal_approx(c.saturation, 0.001)
	EnemyLook.clarity = null
	assert_object(EnemyLook.material_for(ENEMY, null)).is_same(plain)


func test_arena_sets_it_from_the_stage() -> void:
	var arena := Arena.new()
	add_child(auto_free(arena))
	arena.apply_theme(NORYANG)
	assert_object(EnemyLook.clarity).is_same(NORYANG.enemy_clarity)
	arena.apply_theme(HANSAN)
	assert_object(EnemyLook.clarity).is_null()


func test_noryang_deck_fire_draws_embers_not_grass() -> void:
	for i in [1, 2, 3]:
		var d := load("res://data/stages/hazards/noryang_fire_%d.tres" % i) as FireData
		assert_bool(d.dry_embers).override_failure_message(str(i)).is_true()
