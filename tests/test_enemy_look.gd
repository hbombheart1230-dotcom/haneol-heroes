extends GdUnitTestSuite
## 적이 잘 보이게: 군대별 테두리·밝기 재질 (shaders/enemy_rim.gdshader), 데이터, 스프라이트 연결.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _all_enemy_data() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d:  # enemy_ai.tres 같은 공통 데이터는 건너뛴다
			out.append(d)
	return out


func test_no_rim_means_no_material() -> void:
	var d := EnemyData.new()
	assert_object(EnemyLook.material_for(d)).is_null()
	assert_object(EnemyLook.material_for(null)).is_null()


func test_material_is_shared_and_carries_data() -> void:
	var d: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var m := EnemyLook.material_for(d)
	assert_object(m).is_not_null()
	assert_object(EnemyLook.material_for(d)).is_same(m)
	assert_object(m.shader).is_same(EnemyLook.SHADER)
	assert_float(float(m.get_shader_parameter("rim_width"))).is_equal(d.rim_width)
	assert_float(float(m.get_shader_parameter("tint_mix"))).is_equal(d.tint_mix)


func test_every_enemy_has_a_rim_and_elites_bosses_thicker() -> void:
	for d in _all_enemy_data():
		assert_float(d.rim_color.a).override_failure_message("%s rim" % d.id).is_greater(0.0)
		if d.is_boss or d.is_elite:
			assert_float(d.rim_width).override_failure_message("%s thick" % d.id).is_greater(3.0)
		else:
			# 테두리 폭은 텍스처 화소 단위: 256px 칸(12-09 밝은 굽기)은 같은 화면 두께가 ×256/160. 160px 칸 기준으로 비교
			assert_float(d.rim_width * _px160(d)).override_failure_message("%s thin" % d.id).is_equal_approx(3.0, 0.01)


func test_armies_get_distinct_rims() -> void:
	var w: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var j: EnemyData = load("res://data/enemies/jurchen_soldier.tres")
	var b: EnemyData = load("res://data/enemies/chaser.tres")
	var c: EnemyData = load("res://data/enemies/cc_mouse.tres")
	var rims := [w.rim_color, j.rim_color, b.rim_color, c.rim_color]
	for i in rims.size():
		for k in range(i + 1, rims.size()):
			assert_bool(rims[i].is_equal_approx(rims[k])).is_false()
	# 역할 색 (사용자 12-07 '적이 흐리멍텅', 안 A): 옅게만 물들이고(0.35 이하) 몸은 밝히지 않는다 (망령 먹빛 그대로)
	for e in [w, j, b, c]:
		assert_float(e.tint_mix).is_between(0.01, 0.35)
		assert_float(e.rim_width).is_greater(0.0)
	for e in [w, j, b]:
		assert_float(e.body_lift).is_equal(0.0)
	assert_str(String(c.death_style)).is_equal("paper")  # 다시 만들어도 초충도 죽는 모양 유지


func test_enemy_sprite_uses_look_material() -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/jurchen_heavy.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	assert_object(e.sprite).is_not_null()
	assert_object(e.sprite.material).is_same(EnemyLook.material_for(e.data))  # 같은 종류는 한 재질 (그리기 묶음)


func test_rim_stays_inside_its_sheet_cell() -> void:
	# Codex 79a3232: 이웃 프레임 알파를 읽지 않게 칸 크기를 넘긴다
	var d: EnemyData = load("res://data/enemies/cc_mouse.tres")
	var m := EnemyLook.material_for(d)
	assert_float(float(m.get_shader_parameter("cell_px"))).is_equal(float(d.sprite_sheet.frame_size))


## 역할 색 지킴이 (안 A, 12-07): 물들이는 적은 빨강 쪽 색(예고 전용)을 쓰지 않고 옅게만(0.35 이하) — 먹빛 그대로.
func test_role_tints_stay_off_red_and_dark() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d == null or d.tint_mix <= 0.0:
			continue
		n += 1
		var h := d.army_tint.h * 360.0
		assert_bool(h > 30.0 and h < 330.0).override_failure_message("%s 빨강 쪽 색 %.0f°" % [d.id, h]).is_true()
		assert_float(d.tint_mix).override_failure_message(String(d.id)).is_less_equal(0.35)
		assert_float(d.ink_px_override * _px160(d)).override_failure_message(String(d.id)).is_less_equal(2.0)  # 굵은 테 금지 (12-03), 160px 칸 기준 화면 두께
		# 셰이더는 body·tint·1.25를 섞는다 → 물들이는 색의 밝기×1.25가 1 이하여야 몸이 밝아지지 않는다 (먹빛)
		var tl := d.army_tint.r * 0.299 + d.army_tint.g * 0.587 + d.army_tint.b * 0.114
		assert_float(tl * 1.25).override_failure_message("%s 밝힘" % d.id).is_less_equal(1.005)
	assert_int(n).is_greater_equal(28)
	assert_float(BossInk.data().outline(1).x).is_less_equal(2.0)  # 중간 우두머리 공용 먹도 2px 이하


## 텍스처 화소 → 160px 칸 기준 화소: 160px에서 256px로 다시 구운 시트(12-09, tools/bake/bright_look.py·make_variety_jobs.py,
## 배율 ×160/256)만 같은 화면 두께에 화소가 1.6배 든다. 다른 칸 크기 시트는 예전 규칙 그대로.
func _px160(d: EnemyData) -> float:
	return 160.0 / 256.0 if d.sprite_sheet and d.sprite_sheet.frame_size == 256 else 1.0
