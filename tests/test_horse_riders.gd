extends GdUnitTestSuite
## 기마 4종 말 얹기 (12-22 사용자 OK '4군6진 말 몸+질주 빌리는 안', tools/live3d/horse_rider.gd):
## 요동·객귀 기병(실시간 3D) = 4군6진 말 몸에 앉힌 원래 기수, 요동·거란 고리 기마(졸병 시트) = 그 모델을 구운 새 시트.
## 모습만: 판정·데미지·돌진 수치는 그대로 (시트 경로 말고 EnemyData는 안 바뀜).

const Build := preload("res://tools/live3d/horse_rider_build.gd")
const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const LIVE := ["yodong_rider", "gu_yan_rider"]
const RING := {"yodong_ring_rider": "yodong_rider", "manchuria_ring_rider": "biryeo_soldier"}


func _job(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))


func test_live_riders_use_mounted_model_and_horse_clips() -> void:
	var hc: Dictionary = _job("fg_rider")["live3d_horse"]
	for id in LIVE:
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		assert_str(d.model_path).is_equal("res://assets/live3d/yodong_rider_horse/%s" % ("ghost.tscn" if id == "gu_yan_rider" else "model.scn"))
		for c: Dictionary in d.clips:
			var a := load(String(c["file"])) as Animation
			assert_str(String(c["file"]).get_file()).override_failure_message("%s %s" % [id, c["key"]]).starts_with("horse_")
			assert_int(a.find_track(NodePath("%s:%sFL0" % [d.skeleton_path, Rig.PREFIX]), Animation.TYPE_ROTATION_3D)).is_greater_equal(0)
			var leg := a.find_track(NodePath("%s:LeftUpLeg" % d.skeleton_path), Animation.TYPE_ROTATION_3D)
			assert_int(leg).is_greater_equal(0)
			assert_int(a.track_get_key_count(leg)).override_failure_message("앉은 다리는 고정").is_equal(2)
		assert_bool(d.clip("run").has("start")).is_false()
		assert_float(d.run_px_per_sec).is_greater(0.0)
	var m: Node = (load("res://assets/live3d/yodong_rider_horse/model.scn") as PackedScene).instantiate()
	var skel := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for p: String in Pose.part_names(hc):
		assert_int(skel.find_bone(Rig.PREFIX + p)).is_greater_equal(0)
	var horse := m.find_child("Horse", true, false) as MeshInstance3D
	assert_object(horse).is_not_null()
	var mat := horse.mesh.surface_get_material(0) as BaseMaterial3D
	assert_int(mat.cull_mode).is_equal(BaseMaterial3D.CULL_DISABLED)  # 잘린 틈으로 배경이 비치지 않게
	assert_str(mat.albedo_texture.resource_path).is_equal("res://assets/live3d/yodong_rider_horse/horse_albedo.png")  # 원래 말 그림을 줄인 그물에 다시 구운 것 (12-23)
	m.free()


func test_cut_removes_old_rider_keeps_horse() -> void:
	var cut: Dictionary = _job("yodong_rider")["live3d_horse_rider"]["cut"]
	assert_bool(Build.cut_vertex(Vector3(0.0, 1.3, 0.2), 0.9, 0.1, cut)).is_true()  # 4군6진 기수 윗몸
	assert_bool(Build.cut_vertex(Vector3(0.32, 0.7, 0.3), 0.0, 1.0, cut)).is_true()  # 기수 다리 (몸통 밖)
	assert_bool(Build.cut_vertex(Vector3(0.2, 0.7, 0.3), 0.0, 1.0, cut)).is_false()  # 말 옆구리 (몸통 안)
	assert_bool(Build.cut_vertex(Vector3(0.0, 1.2, -0.4), 0.0, 0.0, cut)).is_true()  # 등에 멘 통
	assert_bool(Build.cut_vertex(Vector3(0.0, 0.8, -0.8), 0.0, 1.0, cut)).is_false()  # 말 엉덩이
	assert_bool(Build.cut_vertex(Vector3(0.0, 1.2, 0.6), 0.0, 1.0, cut)).is_false()  # 갈기·목
	assert_float(Build.barrel(0.7, cut["barrel"])).is_equal_approx(0.258, 0.001)


func test_ring_riders_have_mounted_sheets_same_timing() -> void:
	for id: String in RING:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var old := load("res://assets/sprites/%s/%s.tres" % [RING[id], RING[id]]) as SpriteSheetSet
		assert_str(d.sprite_sheet.resource_path).is_equal("res://assets/sprites/%s/%s.tres" % [id, id])
		for a in old.anim_names:
			assert_bool(d.sprite_sheet.has_anim(a)).override_failure_message("%s %s" % [id, a]).is_true()
			if old.is_loop(a):  # 도는 동작은 한 바퀴 초 (비려 졸병 달리기 12칸·20fps, 12-28 — 고리 기마는 6칸·10fps 그대로)
				assert_float(EnemyMotion.loop_sec(d.sprite_sheet, a)).is_equal_approx(EnemyMotion.loop_sec(old, a), 0.001)
			else:
				assert_int(d.sprite_sheet.frame_count(a)).is_equal(old.frame_count(a))
		assert_int(d.sprite_sheet.frame_size).is_equal(192)
