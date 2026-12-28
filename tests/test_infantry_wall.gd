extends GdUnitTestSuite
## 신라 고구려 보병 벽 (33): 자료가 앞뒤 맞음(군사 수·시트 줄·판정 획·북 때), 군사마다 다른 걸음·크기, 걸음 곡선이 앞으로만 가고 북에서 멎음.

const EVENT := preload("res://data/stages/setpieces/silla_relief_host.tres")


func _scene() -> InfantryWallSceneData:
	return EVENT.show.scene as InfantryWallSceneData


func test_data_is_consistent() -> void:
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	var d := _scene()
	var n := 0
	for r in d.line_counts:
		n += r
	assert_int(n).override_failure_message("줄마다 군사 수의 합 = 시트 낱 수").is_equal(d.crowd.count)
	assert_int(d.poses.size()).is_equal(d.crowd.count)
	var kinds := {}
	for p in d.poses:
		assert_int(p).is_between(0, d.crowd.cells.y - 1)
		kinds[p] = true
	assert_int(kinds.size()).override_failure_message("자세 셋을 섞는다").is_equal(3)
	assert_int(d.crowd.cells.x).is_equal(d.crowd.frames)
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, -1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_int(d.warm_textures().size()).is_equal(4)


func test_each_soldier_walks_his_own_way() -> void:
	var c := SetPieceCrowd.new(_scene().crowd, _scene().seed_value)
	var cells := {}
	var scales := {}
	for i in c.d.count:
		cells[_scene().poses[i] * 10 + c.cell(i, 0.4)] = true
		scales[snappedf(c.scale[i], 0.001)] = true
	assert_int(cells.size()).override_failure_message("같은 순간 걸음 칸이 달라야").is_greater_equal(8)
	assert_int(scales.size()).is_greater_equal(12)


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


## 군사마다 발을 떼는 때가 다르고, 늦게 떼도 앞으로만 가며 판정보다 앞서지 않는다.
func test_soldiers_leave_at_their_own_time_but_never_before_the_blow() -> void:
	var d := _scene()
	var lates := {}
	for i in d.crowd.count:
		var late := InfantryWallPlan.late(d, i)
		assert_float(late).is_between(0.0, d.lag)
		lates[snappedf(late, 0.001)] = true
		var last := -1.0
		for k in 121:
			var v := InfantryWallPlan.stepped(d, k / 100.0, late)
			assert_float(v).is_greater_equal(last)
			assert_float(v).is_less_equal(InfantryWallPlan.stepped(d, k / 100.0) + (0.0 if k <= 100 else 1.0) + 0.0001)
			last = v
	assert_int(lates.size()).is_greater_equal(12)
	assert_float(InfantryWallPlan.late(d, 0)).is_equal(0.0)


## 물보라는 강가 바닥의 물 자리에서만: 들어오는 아래쪽 여울은 젖고, 가운데 땅과 다른 구역은 마른다.
func test_water_only_where_the_riverside_picture_has_it() -> void:
	var d := _scene()
	assert_int(d.water_floors.size()).is_equal(d.water_areas.size())
	var river := d.water_floors[0]
	assert_bool(ResourceLoader.exists(river)).is_true()
	assert_bool(InfantryWallPlan.wet(d, river, Vector2(200, 1400))).is_true()
	assert_bool(InfantryWallPlan.wet(d, river, Vector2(0, 600))).is_false()
	assert_bool(InfantryWallPlan.wet(d, "res://assets/backgrounds/silla_relief_field_camp.png", Vector2(200, 1400))).is_false()
