extends GdUnitTestSuite
## 구루시마·시마즈: 몸이 허옇게 뜨던 것 대신 원래 색 + 옅은 먹 그림자 한 겹 (EnemyData *_override).

const BOSSES := ["myeongnyang_kurushima", "noryang_shimazu"]


## 전장이 남긴 전역 겉모습 값(또렷하게·등급 사다리·우두머리 대비색)을 비운다 — 전체 run에서 앞 시험(전장 장면)이 남긴 값에 흔들리지 않게 (19.1 run 48354734452).
func before_test() -> void:
	_clear_stage_look()


func after_test() -> void:
	_clear_stage_look()


func _clear_stage_look() -> void:
	EnemyLook.clarity = null
	EnemyLook.tier_look = null
	BossInk.stage_color = Color(0, 0, 0, 0)


func _material(id: String) -> ShaderMaterial:
	return EnemyLook.material_for(load("res://data/enemies/%s.tres" % id) as EnemyData)


func test_two_bosses_wear_an_ink_shadow_without_haze() -> void:
	for id in BOSSES:
		var m := _material(id)
		assert_float(float(m.get_shader_parameter("ink_outline_px"))).override_failure_message(id).is_equal(7.0)
		assert_float(float(m.get_shader_parameter("halo_alpha"))).override_failure_message(id).is_equal(0.0)
		# 몸 채도는 데이터 값 그대로 (사용자 12-08 색감: 1.0 → 올림), 허옇게 빠지지 않게 1 아래로는 안 감
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		if id == "noryang_shimazu":  # 12-13: 원래 텍스처라 채도는 대마도 두목과 같은 기본값
			assert_float(d.sat_override).is_less(0.0)
			var ref := _material("tsushima_pirate_chief")
			assert_float(float(m.get_shader_parameter("body_sat"))).is_equal_approx(float(ref.get_shader_parameter("body_sat")), 0.001)
			continue
		# color_fix 우두머리(12-09)는 새 굽기 위라 데이터 채도의 FIX_KEEP_COLOR 몫만 (여전히 1 위)
		var sat := 1.0 + (d.sat_override - 1.0) * EnemyLook.FIX_KEEP_COLOR if d.color_fix else d.sat_override
		assert_float(float(m.get_shader_parameter("body_sat"))).override_failure_message(id).is_equal_approx(sat, 0.001)
		assert_float(d.sat_override).override_failure_message(id).is_greater_equal(1.0)


func test_other_enemies_keep_the_defaults() -> void:
	var d := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	assert_float(d.ink_px_override).is_less(0.0)
	assert_float(d.halo_override).is_less(0.0)


## 시마즈 (12-13 메인): 12-05 다시 칠하기를 지우고 원래 붉은 옻칠 — 테두리·채도는 왜군 대장 기본값 (한산 대장·대마도 두목과 같음).
func test_shimazu_keeps_the_waegun_boss_defaults() -> void:
	var d := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	var ref := load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	assert_float(d.sat_override).is_less(0.0)
	assert_float(d.rim_width).is_equal(ref.rim_width)
	assert_bool(d.rim_color.is_equal_approx(ref.rim_color)).is_true()
