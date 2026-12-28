extends GdUnitTestSuite
## 신라 고구려 보병 벽 (33): 자료가 앞뒤 맞음(군사 수·시트 줄·판정 획·북 때), 군사마다 다른 걸음·크기, 앞으로만 감.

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
	assert_int(n + d.line_counts.size() * d.spare).override_failure_message("줄마다 군사 수의 합 = 시트 낱 수").is_equal(d.crowd.count)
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


## 군사마다 떼는 때가 다르고 쉬지 않고 앞으로만 간다. 사람이 뛸 만한 빠르기: 초당 다섯 걸음 안 (전에는 서른셋).
func test_soldiers_run_at_a_human_pace() -> void:
	var d := _scene()
	var lates := {}
	for i in d.crowd.count:
		var late := InfantryWallPlan.late(d, i)
		assert_float(late).is_between(0.0, d.lag)
		lates[snappedf(late, 0.001)] = true
		var last := 0.0
		for k in 121:
			var v := InfantryWallPlan.gone(d, lerpf(-2.2, d.after, k / 120.0), late)
			assert_float(v).is_greater_equal(last)
			last = v
		assert_float(last).override_failure_message("끝날 때는 화면 밖").is_greater(0.95)
	assert_int(lates.size()).is_greater_equal(12)
	var s := EVENT.sweep.strokes[0]
	var tall := 1600.0  # S20 화면 높이 (월드 px)
	var way := (s.at(1.0, Vector2(720, tall)) - s.at(0.0, Vector2(720, tall))).length()
	var steps := way / (d.march_u.y - d.march_u.x) / (d.crowd.gait.stride * 0.5 * (1.0 - d.crowd.uneven_size))
	assert_float(steps).override_failure_message("초당 걸음 %.1f" % steps).is_less(5.7)


## 판정 획의 머리와 앞줄이 멀리 떨어지지 않는다: 화면 가운데에서 0.17초 안 (사람이 뛸 만한 빠르기를 지키며 줄일 수 있는 데까지).
func test_the_front_line_is_near_the_blow() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	for y: float in [0.25, 0.35, 0.5, 0.6]:
		var p := (1.25 - y) / 1.55
		var blow := lerpf(s.from_u, s.to_u, p)
		var men := lerpf(d.march_u.x, d.march_u.y, p)
		assert_float(absf(blow - men)).override_failure_message("높이 %.2f 어긋남 %.2f초" % [y, men - blow]).is_less(0.175)


## 물보라는 강가 바닥의 물 자리에서만: 들어오는 아래쪽 여울은 젖고, 가운데 땅과 다른 구역은 마른다.
func test_water_only_where_the_riverside_picture_has_it() -> void:
	var d := _scene()
	assert_int(d.water_floors.size()).is_equal(d.water_areas.size())
	var river := d.water_floors[0]
	assert_bool(ResourceLoader.exists(river)).is_true()
	assert_bool(InfantryWallPlan.wet(d, river, Vector2(200, 1400))).is_true()
	assert_bool(InfantryWallPlan.wet(d, river, Vector2(0, 600))).is_false()
	assert_bool(InfantryWallPlan.wet(d, river, Vector2(-300, 1450))).override_failure_message("바위를 디디면 땅").is_false()
	assert_bool(InfantryWallPlan.wet(d, "res://assets/backgrounds/silla_relief_field_camp.png", Vector2(200, 1400))).is_false()


## 북 셋 가운데 화면 안에서 울리는 둘에는 그 순간 디디는 창 군사가 있고, 그때 걸음은 디딘 칸이다. 방패·깃발은 상관없다.
func test_a_spearman_stamps_on_each_drum() -> void:
	var d := _scene()
	var slots := InfantryWallPlan.slots(d)
	var s := EVENT.sweep.strokes[0]
	var count := {}
	for i in slots.size():
		var k := InfantryWallPlan.drum_of(d, s, i, slots[i])
		if d.poses[i] != 1:
			assert_int(k).is_equal(0)
		count[k] = int(count.get(k, 0)) + 1
	assert_int(int(count.get(1, 0))).is_greater_equal(1)
	assert_int(int(count.get(2, 0))).is_greater_equal(1)
	var g := SetPieceGait.new(d.crowd.gait, d.crowd.size, d.crowd.foot)
	for i in slots.size():
		var k := InfantryWallPlan.drum_of(d, s, i, slots[i])
		if k == 0:
			continue
		for tall: float in [1200.0, 1600.0]:  # 폴드·S20
			for n in [1, 5]:
				var beat := lerpf(s.from_u, s.to_u, float(k) / d.steps)
				var way := 1.55 * tall / d.crowd.gait.stride
				var late := InfantryWallPlan.late(d, i)
				g.at(InfantryWallPlan.gone(d, beat, late) * way + InfantryWallPlan.stamp(d, beat, late, way, g.middle(n)), 1, Vector2.UP)
				assert_int(g.cell).override_failure_message("북 %d에 군사 %d는 눌림 칸" % [k, i]).is_equal(n)
				assert_bool(g.grounded).is_true()


## 화면이 옆으로 움직여도 군사는 땅에 붙어 있고, 줄에 빈 데가 없으며, 자리를 옮기는 군사는 늘 화면 밖에 있다.
func test_lanes_stay_on_the_ground_and_leave_no_gap() -> void:
	var d := _scene()
	var slots := InfantryWallPlan.slots(d)
	var rounds := InfantryWallPlan.rounds(d)
	assert_int(slots.size()).is_equal(d.crowd.count)
	assert_int(rounds.size()).is_equal(d.crowd.count)
	for wide: float in [720.0, 1057.0]:  # S20 · 폴드 안쪽
		var last := PackedFloat32Array()
		for k in 260:
			var mid := wide * 0.5 + k * 5.7  # 초속 342px로 옆으로 4초
			var front := []
			for i in slots.size():
				var x := InfantryWallPlan.lane(slots[i].x * wide, mid, rounds[i] * wide)
				if k and absf(x - last[i]) > 0.01:
					assert_float(absf(last[i] - mid)).override_failure_message("화면 밖에서만 옮긴다").is_greater(wide * 0.5 + 130.0)
					last[i] = x
				elif k == 0:
					last.append(x)
				if slots[i].y == 0.0:
					front.append(x)
			front.sort()
			for j in range(1, front.size()):
				assert_float(front[j] - front[j - 1]).override_failure_message("앞줄에 빈 데").is_less(wide * 0.2)
			assert_float(front[0]).is_less(mid - wide * 0.5)
			assert_float(front[-1]).is_greater(mid + wide * 0.5)


## 영웅 앞에서 갈라질 때 한 줄로 몰리지 않는다: 둘레는 비고, 차례와 간격(절반 넘게)은 남는다.
func test_the_line_parts_without_piling_up() -> void:
	var last := 0.0
	for off in range(0, 400, 20):
		var x := off + InfantryWallPlan.part_push(off, 150.0)
		assert_float(x).is_greater_equal(150.0)
		if off > 0:
			assert_float(x - last).is_greater(10.0)
		last = x
	assert_float(InfantryWallPlan.part_push(-30.0, 150.0)).is_equal(180.0)
