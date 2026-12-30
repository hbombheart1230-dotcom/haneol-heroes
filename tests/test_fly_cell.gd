extends GdUnitTestSuite
## 날아가는 동작 동안 3D 카메라가 솟은 몸을 따라 올라간다 (FlyCell, 12-29 총병 중장 등 아홉이 칸 위에서 잘림). 칸 크기는 그대로.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := "res://data/enemies/waegun_gunner_captain.tres"

var _was: Variant


func before_test() -> void:
	_was = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)


func after_test() -> void:
	ProjectSettings.set_setting(Switch.SETTING, _was)


func test_camera_rises_only_while_flying_and_the_body_stays_put() -> void:
	var e := _enemy()
	var rig: Node = EnemySprite3D.rig_of(e)
	var d: Live3DHeroData = rig.data
	var base: Vector2i = rig.viewport.size
	var spot := _hips_on_screen(e, rig)
	rig.play_body("fly", false, -1.0, 0.0)
	FlyCell.tick(e)
	assert_float(rig._cam.v_offset).is_equal_approx(d.fly_raise * d.ortho_size * 0.5, 0.001)
	assert_object(rig.viewport.size).is_equal(base)  # 그리는 픽셀은 그대로
	assert_vector(_hips_on_screen(e, rig)).is_equal_approx(spot, Vector2(0.6, 0.6))  # 같은 3D 자리는 화면에서 그대로
	rig.play_body("idle", false, -1.0, 1.0)
	FlyCell.tick(e)
	assert_float(rig._cam.v_offset).is_between(0.01, d.fly_raise * d.ortho_size * 0.5 - 0.01)  # 섞여 내려오는 동안 따라 내려온다
	for i in 10:
		FlyCell.tick(e)
	assert_float(rig._cam.v_offset).is_equal(0.0)
	assert_float(e.sprite.offset.y).is_equal(0.0)
	assert_bool(e.has_meta(FlyCell.UP)).is_false()


## 신라 술사: 무릎이 꺾여 발이 칸 아래로 나간다 → 카메라를 내린다. 철갑 사마귀는 올린다 (12-30).
func test_the_camera_can_also_go_down() -> void:
	var e := _enemy("res://data/enemies/silla_shaman.tres")
	var rig: Node = EnemySprite3D.rig_of(e)
	var spot := _hips_on_screen(e, rig)
	rig.play_body("fly", false, -1.0, 0.0)
	FlyCell.tick(e)
	assert_float(rig._cam.v_offset).is_less(-0.1)
	assert_vector(_hips_on_screen(e, rig)).is_equal_approx(spot, Vector2(0.6, 0.6))
	FlyCell.leave(e)
	assert_float(rig._cam.v_offset).is_equal(0.0)
	for row: Array in [["silla_shaman", "silla_shaman"], ["cc2_mantis", "cc2_armor_mantis"]]:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % row[1]))
		assert_float(Live3DHeroData.from_job(job).fly_raise).is_equal_approx((load("res://data/live3d/%s.tres" % row[0]) as Live3DHeroData).fly_raise, 0.001)


func test_instant_change_and_leave_put_it_back_at_once() -> void:
	var e := _enemy()
	var rig: Node = EnemySprite3D.rig_of(e)
	rig.play_body("fly", false, -1.0, 0.0)
	FlyCell.tick(e)
	rig.play_body("hit", false, -1.0, 0.0)  # 멈춘 채 바뀌면 섞지 않는다
	FlyCell.tick(e)
	assert_float(rig._cam.v_offset).is_equal(0.0)
	rig.play_body("fly", false, -1.0, 0.0)
	FlyCell.tick(e)
	FlyCell.leave(e)
	assert_float(rig._cam.v_offset).is_equal(0.0)
	assert_float(e.sprite.offset.y).is_equal(0.0)


func test_reused_rig_starts_level() -> void:
	var e := _enemy()
	var rig: Node = EnemySprite3D.rig_of(e)
	rig.raise(0.6)
	rig.reset_for_reuse()
	assert_float(rig._cam.v_offset).is_equal(0.0)


## 잰 몸 범위(아래·위, 원래 칸 절반 = 1, Actions 네 쪽)가 옮긴 칸 안에 든다 · 굽기 자료와 같은 값.
func test_raised_cell_holds_the_leap_and_matches_the_job() -> void:
	for row: Array in [["waegun_gunner_captain", "waegun_gunner", -0.22, 1.35], ["jurchen_bow_captain", "jurchen_archer", -0.14, 1.44],
			["gu_jurchen_bow_chief", "jurchen_archer", -0.14, 1.44], ["khitan_bow_captain", "biryeo_archer", -0.20, 1.33],
			["jurchen_horn", "jurchen_soldier", -0.22, 1.31], ["khitan_shaman", "biryeo_soldier", -0.14, 1.43],
			["cc2_hopper_leader", "cc_grasshopper", -0.23, 1.41], ["cc_hopper_captain", "cc_grasshopper", -0.23, 1.41],
			["cc_beetle_drummer", "cc_beetle", -0.31, 1.26]]:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % row[1]))
		var d := load("res://data/live3d/%s.tres" % row[0]) as Live3DHeroData
		assert_float(d.fly_raise + d.room).override_failure_message(row[0]).is_greater(float(row[3]) + 0.05)
		assert_float(d.fly_raise - d.room).override_failure_message(row[0]).is_less(float(row[2]) - 0.05)
		assert_float(Live3DHeroData.from_job(job).fly_raise).override_failure_message(row[1]).is_equal_approx(d.fly_raise, 0.001)


## 골반 높이의 한 점이 스프라이트에서 그려지는 자리 (px, 스프라이트 원점 기준).
func _hips_on_screen(e: Enemy, rig: Node) -> Vector2:
	return rig.screen_px(Vector3(0, 0.9, 0)) - Vector2(rig.viewport.size) * 0.5 + e.sprite.offset


func _enemy(path: String = CAPTAIN) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e
