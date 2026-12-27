extends GdUnitTestSuite
## 신라 고구려 보병 벽 (33): 자료가 앞뒤 맞음(군사 수·시트 줄·판정 획·북 때), 군사마다 다른 걸음·크기, 걸음 곡선이 앞으로만 가고 북에서 멎음.

const EVENT := preload("res://data/stages/setpieces/silla_relief_host.tres")


func _scene() -> InfantryWallSceneData:
	return EVENT.show.scene as InfantryWallSceneData


func test_data_is_consistent() -> void:
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	var d := _scene()
	assert_int(d.cols * d.rows).override_failure_message("군사 수 = 시트 낱 수").is_equal(d.crowd.count)
	assert_int(d.crowd.cells.x).is_equal(d.crowd.frames)
	assert_int(d.crowd.cells.y).is_equal(1)  # 걷기 한 줄
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, -1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_array(d.warm_textures()).is_not_empty()
	for k: String in ["row_gap", "stagger", "margin", "hop", "steps", "wait_share", "ease_pow", "cycles", "shadow", "spear_tex", "spear_len", "spear_width", "spear_color", "head_len", "head_color", "hand", "front_rows", "lean_deg", "jab_len", "jab_time", "banner_soldiers", "cloth_tex", "pole_len", "cloth_color", "splat_tex", "splat_color", "splat_count", "splat_life", "hero_clear", "cloth_len", "cloth_width", "cloth_wave", "dust_tex", "dust_tint", "dust_life", "dust_size", "shake"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()


func test_each_soldier_walks_his_own_way() -> void:
	var c := SetPieceCrowd.new(_scene().crowd, _scene().seed_value)
	var cells := {}
	var scales := {}
	for i in c.d.count:
		cells[c.cell(i, 0.4)] = true
		scales[snappedf(c.scale[i], 0.001)] = true
	assert_int(cells.size()).override_failure_message("같은 순간 걸음 칸이 달라야").is_greater_equal(8)
	assert_int(scales.size()).is_greater_equal(20)


func test_steps_only_go_forward_and_stand_at_the_drums() -> void:
	var d := _scene()
	var last := -1.0
	for i in 301:
		var v := InfantryWallPlan.stepped(d, i / 300.0)
		assert_float(v).override_failure_message("뒤로 가면 안 됨").is_greater_equal(last)
		last = v
	assert_float(InfantryWallPlan.stepped(d, 0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(InfantryWallPlan.stepped(d, 1.0)).is_equal_approx(1.0, 0.0001)
	for k in range(1, d.steps + 1):  # 북(도착)에 진행 = k/steps, 그 뒤 wait_share 몫은 선 채
		assert_float(InfantryWallPlan.stepped(d, float(k) / d.steps)).is_equal_approx(float(k) / d.steps, 0.0001)
		if k < d.steps:
			var after := (k + d.wait_share * 0.9) / d.steps
			assert_float(InfantryWallPlan.stepped(d, after)).override_failure_message("북 뒤 딱 섬").is_equal_approx(float(k) / d.steps, 0.0001)
	assert_float(d.wait_share).is_between(0.2, 0.4)

