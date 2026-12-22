extends GdUnitTestSuite
## 기마 적 말 질주 (12-21 사용자 "4군6진 기마병 말이 완전 회전목마" → CC0 말의 진짜 질주, tools/live3d/horse_mount.gd).
## 모습만 바꾼다: 판정·데미지·돌진 동선은 그대로 (gallop_run.gd·EnemyData는 이 작업이 건드리지 않음).

const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const IDS := ["fg_rider"]


func _job(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))


func test_clips_use_horse_tracks() -> void:
	for id in IDS:
		var c: Dictionary = _job(id)["live3d_horse"]
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		for key: String in c["clips"]:
			var clip := d.clip(key)
			assert_str(String(clip.get("file", ""))).override_failure_message("%s %s" % [id, key]) \
				.is_equal("res://assets/live3d/%s/anims/horse_%s.res" % [id, key])
			var a := load(String(clip["file"])) as Animation
			for p: String in Pose.part_names(c):
				assert_int(a.find_track(NodePath("%s:%s%s" % [d.skeleton_path, Rig.PREFIX, p]), Animation.TYPE_ROTATION_3D)) \
					.override_failure_message("%s %s %s" % [id, key, p]).is_greater_equal(0)
			assert_int(a.find_track(NodePath("%s:Hips" % d.skeleton_path), Animation.TYPE_ROTATION_3D)).is_greater_equal(0)
		var run := d.clip("run")
		assert_bool(bool(run.get("loop", false))).is_true()
		assert_bool(run.has("start") or run.has("end")).is_false()  # 질주 바퀴 전체 (끝 = 처음)
		assert_float(d.run_px_per_sec).override_failure_message("%s run_px" % id).is_greater(0.0)


func test_model_has_horse_root_bones_and_rider_hand_binds() -> void:
	for id in IDS:
		var c: Dictionary = _job(id)["live3d_horse"]
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		var m: Node = (load(d.model_path) as PackedScene).instantiate()
		var skel := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for p: String in Pose.part_names(c):
			var b := skel.find_bone(Rig.PREFIX + p)
			assert_int(b).override_failure_message("%s %s" % [id, p]).is_greater_equal(0)
			assert_int(skel.get_bone_parent(b)).is_equal(-1)
		var mi := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		assert_int(RigidWeapon.bind_index(mi.skin, skel, "RightHand")).is_greater_equal(0)  # 무기 손뼈 (12-16 활 손뼈) 그대로
		m.free()


func test_weights_split_legs_neck_tail_and_leave_rider() -> void:
	var c: Dictionary = _job("fg_rider")["live3d_horse"]
	var hoof := Rig.weights_for(Vector3(0.13, 0.06, 0.40), c)  # 앞 왼발 발굽 근처 → 아래 마디
	assert_float(float(hoof.get("FL1", 0.0))).is_greater(0.9)
	assert_float(_sum(Rig.weights_for(Vector3(0.0, 1.0, 0.1), c))).is_equal(0.0)  # 안장·기수 다리 = Hips 그대로
	var head := Rig.weights_for(Vector3(0.0, 0.95, 0.95), c)
	assert_float(float(head.get("Head", 0.0)) + float(head.get("Neck3", 0.0))).is_greater(0.9)
	var tail := Rig.weights_for(Vector3(0.0, 0.6, -0.95), c)
	assert_float(_sum(tail)).is_equal_approx(1.0, 0.001)
	assert_float(_sum(Rig.weights_for(Vector3(0.1, 0.45, 0.3), c))).is_between(0.0, 1.0001)  # 배 아래 섞임 = 몫 합 ≤ 1


func _sum(w: Dictionary) -> float:
	var s := 0.0
	for k in w:
		s += float(w[k])
	return s
