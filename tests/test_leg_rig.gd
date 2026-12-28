extends GdUnitTestSuite
## 12-29 여진 숲 용사·객귀 성벽 궁수: 자동 뼈대에 다리뼈가 없어 발이 손을 따라 끌려가고, 도끼·활은 등에 남은 채 빈손으로 치던 것 (LegRig·BladeTwin).

const Rig := preload("res://tools/bake/leg_rig.gd")
const IDS := ["fg_forest_brave", "gu_yan_wall_archer"]
const LEGS := ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]


func _model(id: String) -> Node:
	return auto_free((load("res://assets/live3d/%s/model.scn" % id) as PackedScene).instantiate())


func _mesh(model: Node) -> MeshInstance3D:
	return model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


## 꼭짓점마다 가장 무거운 묶음의 뼈 이름.
func _bones(mi: MeshInstance3D) -> PackedStringArray:
	var a := mi.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / n
	var out := PackedStringArray()
	for i in n:
		var best := i * per
		for j in range(i * per, i * per + per):
			if w[j] > w[best]:
				best = j
		out.append(String(mi.skin.get_bind_name(bones[best])))
	return out


func test_feet_follow_the_leg_bones_not_the_hands() -> void:
	for id: String in IDS:
		var mi := _mesh(_model(id))
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var names := _bones(mi)
		var all := 0
		var good := 0
		for i in v.size():
			if v[i].y < 0.3:
				all += 1
				good += 1 if LEGS.has(names[i]) else 0
		assert_int(all).is_greater(300)
		assert_float(float(good) / all).override_failure_message(id).is_greater(0.98)


func test_packed_clips_move_the_new_legs() -> void:
	for id: String in IDS:
		var an := load(String((load("res://data/live3d/%s.tres" % id) as Live3DHeroData).clip("run")["file"])) as Animation
		for leg: String in ["LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"]:
			var swing := 0.0
			for t in an.get_track_count():
				if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(an.track_get_path(t)).ends_with(":" + leg):
					var first := an.rotation_track_interpolate(t, 0.0)
					for k in 10:
						swing = maxf(swing, first.angle_to(an.rotation_track_interpolate(t, an.length * k / 10.0)))
			assert_float(swing).override_failure_message("%s run %s" % [id, leg]).is_greater(0.2)


func test_the_weapon_is_bound_to_the_striking_hand() -> void:
	for pair: Array in [["fg_forest_brave", "RightHand"], ["gu_yan_wall_archer", "LeftHand"]]:
		var n := 0
		for b in _bones(_mesh(_model(pair[0]))):
			n += 1 if b == pair[1] else 0
		assert_int(n).override_failure_message(str(pair)).is_greater(300)


func test_applying_twice_changes_nothing() -> void:
	var model := _model(IDS[0])
	var mi := _mesh(model)
	var was := mi.mesh
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/fg_forest_brave.json"))
	assert_int(Rig.apply(model, job["leg_rig"])).is_equal(0)
	assert_object(mi.mesh).is_same(was)


func test_leg_weights_add_up_and_far_cloth_stays_on_the_thigh() -> void:
	var made := {"Left": PackedInt32Array([1, 2, 3, 4]), "Right": PackedInt32Array([5, 6, 7, 8])}
	var joints := {"Left": [[0.1, 0.9, 0.0], [0.1, 0.5, 0.0], [0.1, 0.1, 0.0], [0.1, 0.02, 0.1]],
		"Right": [[-0.1, 0.9, 0.0], [-0.1, 0.5, 0.0], [-0.1, 0.1, 0.0], [-0.1, 0.02, 0.1]]}
	for p: Vector3 in [Vector3(0.1, 0.02, 0.05), Vector3(0.1, 0.3, 0.0), Vector3(0.0, 0.7, 0.1), Vector3(0.3, 0.3, 0.0), Vector3(0.0, 1.2, 0.0)]:
		var sum := 0.0
		for b: int in Rig.leg_weights(p, made, joints, 0, 0.1):
			sum += Rig.leg_weights(p, made, joints, 0, 0.1)[b]
		assert_float(sum).is_equal_approx(1.0, 0.001)
	assert_float(float(Rig.leg_weights(Vector3(0.1, 0.02, 0.05), made, joints, 0, 0.1).get(3, 0.0))).is_greater(0.9)  # 발
	assert_float(float(Rig.leg_weights(Vector3(0.1, 0.3, 0.0), made, joints, 0, 0.1).get(2, 0.0))).is_greater(0.9)  # 정강이
	assert_float(float(Rig.leg_weights(Vector3(0.4, 0.3, 0.0), made, joints, 0, 0.1).get(1, 0.0))).is_greater(0.9)  # 먼 자락
