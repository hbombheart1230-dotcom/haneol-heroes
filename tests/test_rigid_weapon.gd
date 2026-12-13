extends GdUnitTestSuite
## 굽기 도구: 손에 든 무기를 손뼈에만 묶기 (tools/bake/rigid_weapon.gd). 창·붓이 다리 뼈에 묶여 구겨지던 문제.


func test_only_vertices_inside_the_boxes_are_bound_to_the_hand() -> void:
	var verts := PackedVector3Array([Vector3(-0.4, 0.2, 0.2), Vector3(0.0, 1.0, 0.0), Vector3(-0.45, 1.5, 0.2)])
	var bones := PackedInt32Array([20, 21, 0, 0, 3, 2, 0, 0, 14, 15, 0, 0])
	var weights := PackedFloat32Array([0.6, 0.4, 0, 0, 0.7, 0.3, 0, 0, 0.9, 0.1, 0, 0])
	var boxes := [[-0.5, 0.0, 0.1, -0.35, 0.9, 0.3], [-0.6, 1.2, 0.0, -0.3, 2.0, 0.4]]
	var n := RigidWeapon.rebind(verts, bones, weights, boxes, 15)
	assert_int(n).is_equal(2)
	assert_array(Array(bones.slice(0, 4))).is_equal([15, 0, 0, 0])  # 창 아래쪽: 다리 뼈 → 손뼈
	assert_array(Array(weights.slice(0, 4))).is_equal([1.0, 0.0, 0.0, 0.0])
	assert_array(Array(bones.slice(4, 8))).is_equal([3, 2, 0, 0])  # 몸통은 그대로
	assert_float(weights[4]).is_equal_approx(0.7, 0.001)
	assert_array(Array(bones.slice(8, 12))).is_equal([15, 0, 0, 0])


func test_no_boxes_or_missing_bone_changes_nothing() -> void:
	var verts := PackedVector3Array([Vector3.ZERO])
	var bones := PackedInt32Array([1, 2, 0, 0])
	var weights := PackedFloat32Array([0.5, 0.5, 0, 0])
	assert_int(RigidWeapon.rebind(verts, bones, weights, [], 3)).is_equal(0)
	assert_int(RigidWeapon.rebind(verts, bones, weights, [[-1, -1, -1, 1, 1, 1]], -1)).is_equal(0)
	assert_array(Array(bones)).is_equal([1, 2, 0, 0])


func test_long_weapon_heroes_have_rigid_boxes_in_their_bake_jobs() -> void:
	for h in ["gwanggaeto", "shin_saimdang"]:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % h))
		assert_bool(job.has("rigid")).is_true()
		assert_str(String(job["rigid"]["bone"])).is_equal("RightHand")
		assert_int((job["rigid"]["boxes"] as Array).size()).is_greater(0)


## 캡슐(숫자 7개): 비스듬한 자루를 따라 r 안만 묶고, 자루 옆(소매)은 그대로.
func test_capsule_follows_a_slanted_shaft() -> void:
	var cap := [[0.0, 0.0, 0.0, 0.0, 2.0, 0.2, 0.03]]
	assert_bool(RigidWeapon.inside(Vector3(0.0, 1.0, 0.1), cap)).is_true()  # 자루 가운데
	assert_bool(RigidWeapon.inside(Vector3(0.02, 1.0, 0.1), cap)).is_true()
	assert_bool(RigidWeapon.inside(Vector3(0.0, 1.0, 0.0), cap)).is_false()  # 10cm 옆 = 소매
	assert_bool(RigidWeapon.inside(Vector3(0.0, 2.2, 0.2), cap)).is_false()  # 끝을 넘음
	assert_bool(RigidWeapon.inside(Vector3(0.0, 1.0, 0.1), [[-1, -1, -1, 1, 1, 1]])).is_true()  # 상자는 그대로


## 겨누는 것의 끝을 앞쪽으로: 부모·뼈가 어떻게 돌아 있어도 돌린 뒤의 겨눈 쪽이 want가 된다.
func test_level_weapon_turns_the_aim_forward() -> void:
	var parent := Basis(Vector3(1, 1, 0).normalized(), 0.7)
	var bone := parent * Basis(Vector3(0, 1, 1).normalized(), -1.1)
	var dir := Vector3(0.2, -0.9, 0.4).normalized()
	var want := Vector3(1, 0, 0)
	var q := LevelWeapon.local_rotation(parent, bone, dir, want)
	var after := parent * Basis(q)
	assert_vector(after * (bone.inverse() * dir)).is_equal_approx(want, Vector3.ONE * 0.001)


## 두 손 무기 (12-13 묵포도 산적 다람쥐: 단검 둘): 굽기 작업의 "rigid"가 목록이면 실시간 설정은 비워 둔다 (pack_model이 묶어 저장).
func test_two_hand_rigid_list_is_left_to_pack_model() -> void:
	var job := {"model": "res://x.glb", "rigid": [{"bone": "LeftHand", "boxes": []}, {"bone": "RightHand", "boxes": []}]}
	assert_bool(Live3DHeroData.from_job(job).rigid.is_empty()).is_true()
	job["rigid"] = {"bone": "RightHand", "boxes": [[0, 0, 0, 1, 1, 1]]}
	assert_str(String(Live3DHeroData.from_job(job).rigid["bone"])).is_equal("RightHand")


func test_mukpodo_bandit_binds_both_daggers() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/mukpodo_squirrel.json"))
	assert_array((job["rigid"] as Array).map(func(r: Dictionary) -> String: return String(r["bone"]))).is_equal(["LeftHand", "RightHand"])
	assert_bool(job.has("recolor")).is_false()  # 원래 텍스처 색 그대로
