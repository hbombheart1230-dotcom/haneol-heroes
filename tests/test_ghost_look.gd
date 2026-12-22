extends GdUnitTestSuite
## 망령 표현 (사람 모습으로 굽고 수묵·후처리로): 군대별 망령 색, 셰이더 값, 발밑 도깨비불.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func after_test() -> void:
	GameSettings.lesson_heroes = PackedStringArray()  # 판을 끝낸 시험이 '지난 판의 가르침' 표시를 다음 시험에 남기지 않게
	GameSettings.save_settings(GameSettings.test_path())  # 시험 설정 파일에도 (main.tscn이 열 때 파일에서 다시 읽는다)


func test_each_army_has_its_own_ghost_color_and_insects_have_none() -> void:
	for id in ["waegun_soldier", "waegun_commander", "jurchen_soldier", "jurchen_chieftain", "chaser", "boss_general"]:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_float(d.ghost_color.a).is_greater(0.0)
	var w: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var j: EnemyData = load("res://data/enemies/jurchen_soldier.tres")
	var k: EnemyData = load("res://data/enemies/chaser.tres")
	assert_bool(w.ghost_color.is_equal_approx(j.ghost_color)).is_false()
	assert_bool(j.ghost_color.is_equal_approx(k.ghost_color)).is_false()
	var bug: EnemyData = load("res://data/enemies/cc_beetle.tres")
	assert_float(bug.ghost_color.a).is_equal(0.0)  # 그림 속 곤충은 망령이 아니다
	var boss: EnemyData = load("res://data/enemies/waegun_commander.tres")
	assert_float(boss.ghost_fire_scale).is_equal(0.0)  # 3D 우두머리는 발밑 불 없음 (옷자락 위 불꽃이 비침으로 읽힘, 사용자 12-08)
	assert_float(boss.ghost_color.a).is_greater(0.0)  # 발쪽 물듦·테두리 일렁임은 남김


func test_shader_gets_ghost_params() -> void:
	var d: EnemyData = load("res://data/enemies/jurchen_soldier.tres")
	var m := EnemyLook.material_for(d)
	assert_object(m).is_not_null()
	assert_bool((m.get_shader_parameter("ghost_color") as Color).is_equal_approx(d.ghost_color)).is_true()
	assert_float(m.get_shader_parameter("ghost_body_alpha")).is_equal(d.ghost_body_alpha)


func test_ghost_fire_lists_only_living_ghosts() -> void:
	var gf: GhostFire = auto_free(GhostFire.new())
	add_child(gf)
	var ghost: Enemy = ENEMY_SCENE.instantiate()
	ghost.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(auto_free(ghost))
	var bug: Enemy = ENEMY_SCENE.instantiate()
	bug.data = load("res://data/enemies/cc_beetle.tres")
	add_child(auto_free(bug))
	var boss: Enemy = ENEMY_SCENE.instantiate()  # 불 배율 0인 우두머리는 목록에 없다
	boss.data = load("res://data/enemies/waegun_commander.tres")
	add_child(auto_free(boss))
	await get_tree().process_frame
	assert_int(gf.fires().size()).is_equal(1)
	ghost.health.kill()
	assert_int(gf.fires().size()).is_equal(0)


func test_main_scene_has_ghost_fire_layer() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	assert_object(main.get_node_or_null("GhostFire") as GhostFire).is_not_null()


## 도깨비불은 모든 불을 삼각형 목록 하나로 (마리마다 그리기 호출을 쌓지 않는다): 불 하나 = 번짐 네모 + 혀마다 휘는 띠 (12-22 붓 불 혀).
func test_ghost_fire_builds_one_triangle_list() -> void:
	var gf: GhostFire = auto_free(GhostFire.new())
	var one := gf.build_mesh([[Vector2.ZERO, 20.0, Color(0.8, 0.5, 0.7, 0.5), 0.0]], 0.3)
	var per_pts := gf.per_points()
	assert_int(per_pts).is_equal(4 + gf.tongues * (GhostFire.SEG + 1) * 2)
	assert_int((one[0] as PackedVector2Array).size()).is_equal(per_pts)
	assert_int((one[1] as PackedColorArray).size()).is_equal(per_pts)
	assert_int((one[3] as PackedVector2Array).size()).is_equal(per_pts)  # 붓 그림 UV
	assert_int((one[2] as PackedInt32Array).size()).is_equal(gf.per_tris() * 3)
	var many := gf.build_mesh([[Vector2.ZERO, 20.0, Color.WHITE, 0.0], [Vector2(50, 0), 30.0, Color.WHITE, 1.0]], 0.3)
	assert_int((many[2] as PackedInt32Array).size()).is_equal(gf.per_tris() * 3 * 2)
	assert_int((many[2] as PackedInt32Array)[gf.per_tris() * 3]).is_equal(per_pts)  # 둘째 불 번호는 이어진다
	assert_object(gf.atlas).is_not_null()
	assert_object(gf.shader).is_not_null()


## 미리 만든 칸을 옮겨 붙여도 예전 자리 (발 + 반지름 × 모양): 번짐 가운데 = 발, 혀 끝은 예전 삼각형 혀 끝 식 (높이만 붓 끝 TIP_K배).
## 혀 뿌리는 발보다 아래 (곧은 밑선이 번짐 속에 묻힌다).
func test_ghost_fire_frames_match_the_formula() -> void:
	var gf: GhostFire = auto_free(GhostFire.new())
	var foot := Vector2(30, -40)
	var r := 22.0
	var rw := 30.0  # 너비만 몸 폭 (12-22 '라')
	var theta := GhostFire.CYCLE * 17 / GhostFire.FRAMES
	var mesh := gf.build_mesh([[foot, r, Color.WHITE, theta + 0.001, rw]], 0.0)  # 칸 경계에서 살짝 안쪽 (반올림)
	var pts := mesh[0] as PackedVector2Array
	assert_vector((pts[0] + pts[2]) * 0.5).is_equal_approx(foot, Vector2.ONE * 0.01)
	var pair := (GhostFire.SEG + 1) * 2
	for k in gf.tongues:
		var u := (float(k) / (gf.tongues - 1)) * 2.0 - 1.0
		var h := r * gf.height * (0.65 + 0.35 * sin(theta + k * 1.7)) * (1.0 + absf(u) * gf.edge_lift)
		var tip := foot + Vector2(u * rw * (gf.spread + gf.lean) + sin(theta * 0.6 + k) * rw * gf.width * 0.8, -h * GhostFire.TIP_K)
		var top := (pts[4 + k * pair + pair - 2] + pts[4 + k * pair + pair - 1]) * 0.5
		assert_vector(top).is_equal_approx(tip, Vector2.ONE * 0.05)
		assert_float(pts[4 + k * pair].y).is_greater(foot.y)  # 뿌리는 발 아래
	assert_int(GhostFire.frame_of(theta + GhostFire.CYCLE + 0.001)).is_equal(17)
	var again := gf.build_mesh([[foot, r, Color.WHITE, 0.0], [foot, r, Color.RED, 0.0], [foot, r, Color.WHITE, 0.0]], 0.0)
	var order := (again[2] as PackedInt32Array).duplicate()
	order.sort()
	assert_int(order[order.size() - 1]).is_equal((again[0] as PackedVector2Array).size() - 1)


func test_elite_fire_color_overrides_only_the_foot_fire() -> void:
	var d := EnemyData.new()
	d.ghost_color = Color(0.2, 0.4, 0.6, 0.5)
	assert_that(GhostFire._color(d, 0.5)).is_equal(Color(0.2, 0.4, 0.6, 0.25))  # 진영 불꽃 없으면 군대 색
	d.fire_color = Color(1, 0.3, 0.75, 0.6)
	assert_that(GhostFire._color(d, 0.5)).is_equal(Color(1, 0.3, 0.75, 0.3))
	assert_that(d.ghost_color).is_equal(Color(0.2, 0.4, 0.6, 0.5))  # 몸 물듦·테두리 색은 그대로


func test_new_elites_have_faction_fire_and_presence() -> void:
	for id in ["my_raid_warrior", "ny_twin_blade", "fg_forest_brave", "gu_khitan_bow", "yodong_elite_captain"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(d.fire_color.a).override_failure_message(id).is_greater(0.0)
		assert_float(d.ghost_fire_scale).override_failure_message(id).is_equal(1.6)


## 12-22: 불은 몸 아래 층 (몸 앞을 가리지 않게) — 적 무리(EnemySpawner)보다 먼저 그리는 한 노드.
func test_ghost_fire_draws_under_enemy_bodies() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	var gf := main.get_node("GhostFire") as Node2D
	var sp := main.get_node("EnemySpawner") as Node2D
	assert_int(gf.get_index()).is_less(sp.get_index())
	assert_int(gf.z_index).is_less_equal(sp.z_index)


## 12-22: 기마는 말굽 바닥선에 (잰 값이 모두 있고, 예전 보병 자리 0.55r보다 아래).
func test_mount_fire_sits_on_hoof_line() -> void:
	for id in EnemyMotionData.get_default().mount_ids:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(is_nan(StrideTable.get_default().foot_of(d.sprite_sheet))).override_failure_message(id).is_false()
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = d
		add_child(auto_free(e))
		await get_tree().process_frame
		assert_float(GhostFire.foot_y(e)).override_failure_message(id).is_greater(e.body_radius * 0.55)
	var foot: Enemy = ENEMY_SCENE.instantiate()
	foot.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(auto_free(foot))
	await get_tree().process_frame
	assert_float(GhostFire.foot_y(foot)).is_equal_approx(foot.body_radius * 0.55, 0.001)  # 보병은 그대로


## 12-22 '라': 너비는 그려진 몸 폭 (기마는 더 넓게), 등급 크기보다 작지 않고 상한까지만 (이웃 불과 띠가 되지 않게).
func test_fire_width_follows_drawn_body_with_cap() -> void:
	var gf: GhostFire = auto_free(GhostFire.new())
	for id in ["yodong_elite_captain", "yodong_rider", "waegun_soldier"]:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = load("res://data/enemies/%s.tres" % id)
		add_child(auto_free(e))
		await get_tree().process_frame
		var r := e.body_radius * 1.5
		var w := gf.wide_of(e, r)
		assert_float(w).override_failure_message(id).is_between(r, r * gf.wide_cap)
	gf.body_wide = 0.0
	assert_float(gf.wide_of(auto_free(ENEMY_SCENE.instantiate()), 9.0)).is_equal(9.0)
