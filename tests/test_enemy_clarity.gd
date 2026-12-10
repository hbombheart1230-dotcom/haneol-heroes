extends GdUnitTestSuite
## 어두운 전장의 적 또렷하게 (EnemyClarity): 그 전장만 망령이 약해지고 색이 맑아진다. 1장은 그대로.

const NORYANG := preload("res://data/stages/noryang_1598.tres")
const HANSAN := preload("res://data/stages/hansan_1592.tres")
## 노량에 빌려 온 1장 졸병 (color_fix 없음): 전장 보정이 그대로 실린다. color_fix 적은 아래 따로.
const ENEMY := preload("res://data/enemies/waegun_soldier.tres")
const FIXED := preload("res://data/enemies/noryang_ashigaru.tres")


## 전장이 남긴 전역 겉모습 값(또렷하게·등급 사다리·우두머리 대비색)을 비운다 — 전체 run에서 앞 시험(전장 장면)이 남긴 값에 흔들리지 않게 (19.1 run 48354734452).
func before_test() -> void:
	_clear_stage_look()


func after_test() -> void:
	_clear_stage_look()


func _clear_stage_look() -> void:
	EnemyLook.clarity = null
	EnemyLook.tier_look = null
	BossInk.stage_color = Color(0, 0, 0, 0)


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
	# 적 자료가 정한 채도(sat_override, 역할 색 12-07)가 있으면 그것이 마지막에 이긴다 (EnemyLook._override)
	var sat := ENEMY.sat_override if ENEMY.sat_override >= 0.0 else c.saturation
	assert_float(clear.get_shader_parameter("body_sat")).is_equal_approx(sat, 0.001)
	EnemyLook.clarity = null
	assert_object(EnemyLook.material_for(ENEMY, null)).is_same(plain)
	# 자료 채도가 없는 적은 전장 채도를 그대로 받는다 (역할 색이 없는 적 대신 복사본으로)
	var bare := ENEMY.duplicate() as EnemyData
	bare.sat_override = -1.0
	EnemyLook.clarity = c
	assert_float(EnemyLook.material_for(bare, null).get_shader_parameter("body_sat")).is_equal_approx(c.saturation, 0.001)
	EnemyLook.clarity = null


## 우두머리 몸 색은 그대로 (망령만 약해진다). 발밑 도깨비불은 전장 배율만큼 옅어진다.
func test_boss_body_is_untouched_and_fire_is_fainter() -> void:
	var boss := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	EnemyLook.clarity = null
	var plain := EnemyLook.material_for(boss, null)
	EnemyLook.clarity = NORYANG.enemy_clarity
	var clear := EnemyLook.material_for(boss, null)
	for key in ["body_lift", "body_contrast", "body_sat"]:
		assert_float(clear.get_shader_parameter(key)).override_failure_message(key).is_equal_approx(plain.get_shader_parameter(key), 0.001)
	var e := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.data = ENEMY
	add_child(auto_free(e))
	e.set_physics_process(false)
	var fire := GhostFire.new()
	add_child(auto_free(fire))
	var faint: float = (fire.fires()[0][2] as Color).a
	assert_float(faint).is_equal_approx(ENEMY.ghost_color.a * NORYANG.enemy_clarity.fire_scale, 0.001)
	EnemyLook.clarity = null
	assert_float((fire.fires()[0][2] as Color).a).is_equal_approx(ENEMY.ghost_color.a, 0.001)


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


## color_fix 적 (12-09 칙칙함 전체 펴기): 전장 보정 중 밝힘·번짐은 FIX_KEEP, 채도·대비는 FIX_KEEP_COLOR 몫만, 어둡게 하는 밝힘은 그대로.
func test_color_fix_keeps_a_share_of_stage_compensation() -> void:
	var c := NORYANG.enemy_clarity
	EnemyLook.clarity = c
	var m := EnemyLook.material_for(FIXED, null)
	assert_float(m.get_shader_parameter("color_fix")).is_equal(1.0)
	assert_float(m.get_shader_parameter("body_lift")).is_equal_approx((FIXED.body_lift + c.lift_add) * EnemyLook.FIX_KEEP, 0.001)
	var sat := 1.0 + (FIXED.sat_override - 1.0) * EnemyLook.FIX_KEEP_COLOR
	assert_float(m.get_shader_parameter("body_sat")).is_equal_approx(sat, 0.001)
	EnemyLook.clarity = null
