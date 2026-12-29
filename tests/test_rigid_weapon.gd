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


## 12-13 이만주: 칼날이 위팔·허벅지 뼈에 묶여 휘던 것 → 가공 모델에서 rigid 캡슐 안 정점은 모두 손뼈 100%.
func test_four_garrisons_chief_blade_is_bound_to_the_hand_in_the_packed_model() -> void:
	assert_int(_bound_in_packed("four_garrisons_chief", "four_garrisons_chief")).is_greater(1100)


## 12-13 적장 4: 거란 언월도(손), 와키자카 등 깃대·깃발(등뼈), 구루시마 칼날(칼자루 뼈)도 한 뼈에 100%.
## 하한 = 12-13 가공 때 묶인 정점 수(이만주 1177, 아래 2060·1835·61)보다 조금 낮게 — 캡슐이 빠지거나 줄면 깨진다.
func test_khitan_glaive_is_bound_to_the_hand() -> void:
	assert_int(_bound_in_packed("biryeo_chieftain", "biryeo_chieftain")).is_greater(1900)


func test_wakizaka_banner_pole_and_cloth_are_bound_to_the_spine() -> void:
	assert_int(_bound_in_packed("waegun_commander", "waegun_commander")).is_greater(1700)


func test_kurushima_blade_is_bound_to_the_hilt_bone() -> void:
	assert_int(_bound_in_packed("myeong_kurushima", "myeong_kurushima")).is_greater(55)


## 12-16 사용자 "4군6진 기마병 창이 휜다": 다라치 활이 손뼈와 말 엉덩이 상자(Hips, 키 1.0 아래)에 반씩 묶여 Z로 꺾임
## → rigid 목록 둘째(손)가 활대·주먹을 다시 손뼈에. 하한 = 12-16 가공 때 손에 묶인 정점(활 678 중 캡슐 안)보다 조금 낮게.
func test_four_garrisons_rider_bow_is_bound_to_the_hand() -> void:
	assert_int(_bound_in_packed("fg_rider", "fg_rider", 1)).is_greater(200)  # 12-23 세모를 줄여 정점이 677 → 216


## 굽기 설정의 rigid 캡슐 안 정점이 모두 그 뼈 100%인지 보고 그 수를 돌려준다 (rigid가 목록이면 at번째).
func _bound_in_packed(job_name: String, model_dir: String, at := -1) -> int:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % job_name))
	var rig: Dictionary = job["rigid"] if at < 0 else job["rigid"][at]
	var boxes: Array = rig["boxes"]
	# 장면을 만들지 않고 저장된 첫 스킨 메시만 읽는다 (나팔수 모델은 만들고 지우면 뿔 소품 노드 하나가 고아로 남는다 — 예전 모델도 같음, 12-16)
	var st := (load("res://assets/live3d/%s/model.scn" % model_dir) as PackedScene).get_state()
	var mesh: ArrayMesh = null
	var skin: Skin = null
	for ni in st.get_node_count():
		if st.get_node_type(ni) != &"MeshInstance3D":
			continue
		for pi in st.get_node_property_count(ni):
			match st.get_node_property_name(ni, pi):
				&"mesh": mesh = st.get_node_property_value(ni, pi)
				&"skin": skin = st.get_node_property_value(ni, pi)
		break
	var bone := RigidWeapon.bind_index(skin, null, String(rig["bone"]))
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var n := 0
	for i in verts.size():
		if RigidWeapon.inside(verts[i], boxes):
			n += 1
			assert_int(bones[i * per]).is_equal(bone)
			assert_float(weights[i * per]).is_equal_approx(1.0, 0.001)
	return n


## cut: 상자 안 정점을 한 점으로 (바닥에 꺾여 누운 칼끝 → 뾰족한 끝).
func test_cut_gathers_the_bent_tip_into_one_point() -> void:
	var verts := PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1.1, 0, 0)])
	assert_int(RigidWeapon.hide_verts(verts, [[0.9, -0.1, -0.1, 1.2, 0.1, 0.1]], Vector3(0.8, 0, 0))).is_equal(2)
	assert_vector(verts[1]).is_equal(Vector3(0.8, 0, 0))
	assert_vector(verts[0]).is_equal(Vector3.ZERO)


## 12-13 빈손 정예 6종: 다른 적의 칼·창을 오려(tools/bake/weapon_cut.gd) 손뼈에 소품으로 붙여 굽는다. 쌍칼은 두 손.
func test_empty_handed_elites_bake_with_a_weapon_prop_on_the_hand() -> void:
	var want := {"silla_elite_captain": 1, "yodong_elite_captain": 1, "tsushima_elite_captain": 1,
		"ny_twin_blade": 2, "ny_fire_warrior": 1, "my_raid_warrior": 1,
		"gu_khitan_bow": 1, "fg_hunt_bowman": 1}
	for id: String in want:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))
		var props: Array = job.get("prop", [])
		assert_int(props.size()).override_failure_message(id).is_equal(want[id])
		for p: Dictionary in props:
			assert_str(String(p["shape"])).is_equal("glb")
			assert_str(String(p["path"])).starts_with("res://assets/live3d/props/")  # 내보내는 폴더 (12-15: assets/models/*는 APK에 없음)
			assert_bool(ResourceLoader.exists(String(p["path"]))).is_true()
			assert_bool(String(p["bone"]) in ["RightHand", "LeftHand"]).is_true()


## 활을 등에 멘 채 빈손으로 쏘던 궁수 둘 (12-29): 게임 모델의 왼손에 활이 붙어 있고, 활은 큰 그림을 끌고 오지 않는다.
func test_two_bowmen_hold_a_bow_in_the_left_hand() -> void:
	for id: String in ["gu_khitan_bow", "fg_hunt_bowman"]:
		var m: Node = auto_free((load("res://assets/live3d/%s/model.scn" % id) as PackedScene).instantiate())
		var att := m.find_children("*", "BoneAttachment3D", true, false)
		assert_int(att.size()).override_failure_message(id).is_equal(1)
		assert_str((att[0] as BoneAttachment3D).bone_name).is_equal("LeftHand")
		var bow := att[0].find_child("Weapon", true, false) as MeshInstance3D
		assert_object(bow).override_failure_message(id).is_not_null()
		assert_int((bow.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture.get_width()).is_less_equal(64)


## 이어진 덩어리가 상자 안에 온전히 들 때만 오린다 (활을 쥔 손가락은 남긴다).
func test_cut_takes_only_islands_wholly_inside() -> void:
	var v := PackedVector3Array([Vector3.ZERO, Vector3(0.1, 0, 0), Vector3(0, 0.1, 0), Vector3(0.05, 0, 0), Vector3(5, 0, 0), Vector3(0, 5, 0)])
	var got: PackedByteArray = load("res://tools/bake/weapon_cut.gd").islands_inside(v, PackedInt32Array([0, 1, 2, 3, 4, 5]), [[-1, -1, -1, 1, 1, 1]])
	assert_array(Array(got)).is_equal([1, 1, 1, 0, 0, 0])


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


## grow (12-16): 캡슐 밖으로 삐져나온 칼날도 삼각형으로 이어져 있으면 부푼 모양 안에서 함께 묶는다. 안 이어진 것·먼 것은 그대로.
func test_grow_takes_the_connected_blade_but_not_the_body() -> void:
	# 0-1-2 칼날 띠 (2는 캡슐 밖 0.05), 3은 같은 자리 솔기, 4-5는 떨어진 몸 (이어지지 않음), 6은 이어졌지만 너무 멀다.
	var verts := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0.05, 0.5, 0), Vector3(0.05, 0.5, 0),
		Vector3(0.04, 0.2, 0), Vector3(0.04, 0.3, 0), Vector3(0.5, 0.5, 0)])
	var idx := PackedInt32Array([0, 1, 2, 4, 5, 4, 1, 2, 6])
	var cap := [[0, 0, 0, 0, 1, 0, 0.01]]
	var sel := RigidWeapon.select(verts, idx, cap, 0.06)
	assert_array(Array(sel)).is_equal([1, 1, 1, 1, 0, 0, 0])
	assert_array(Array(RigidWeapon.select(verts, idx, cap, 0.0))).is_equal([1, 1, 0, 0, 0, 0, 0])


## 12-16 휜 창 (실시간 3D): 요동 나팔수 창·신라 무당 지팡이·여진 족장 철퇴가 손뼈에 (자루 아래가 다리·발끝에 묶여 휘던 것).
func test_horn_spear_is_bound_to_the_hand() -> void:
	assert_int(_bound_in_packed("yodong_horn", "yodong_horn")).is_greater(2200)  # 12-23 세모를 줄여 2310


func test_shaman_staff_is_bound_to_the_hand() -> void:
	assert_int(_bound_in_packed("silla_shaman", "silla_shaman")).is_greater(180)  # 12-23 세모를 줄여 187


func test_chieftain_mace_is_bound_to_the_hand() -> void:
	assert_int(_bound_in_packed("jurchen_chieftain", "jurchen_chieftain")).is_greater(950)


## 칸마다 무기 끝 쪽 (12-28): 정한 방향이 먼저, 안 정한 칸·설정 없는 동작은 그대로(0), 오른쪽 = 몸이 +Z를 볼 때 -X.
func test_aim_dir_per_cell_and_direction() -> void:
	var anim := {"aims": [null, [1, 0]], "aims_dirs": {"6": [null, [0, 0, 1]]}}
	assert_vector(LevelWeapon.aim_dir(anim, 0, 0)).is_equal(Vector3.ZERO)
	assert_vector(LevelWeapon.aim_dir(anim, 0, 1)).is_equal_approx(Vector3(0, 0, 1), Vector3.ONE * 0.001)
	assert_vector(LevelWeapon.aim_dir(anim, 6, 1)).is_equal_approx(Vector3(-1, 0, 0), Vector3.ONE * 0.001)
	assert_vector(LevelWeapon.aim_dir(anim, 0, 5)).is_equal(Vector3.ZERO)
	assert_vector(LevelWeapon.aim_dir({}, 0, 0)).is_equal(Vector3.ZERO)


## 12-29 "이 적들은 예비동작이 안 보여": 칼날이 골반·허벅지·덤 뼈에 묶여 팔만 올라가고 칼은 허리에 남던 넷 → 칼날·주먹이 손뼈에.
## 하한 = 가공 때 캡슐 안 정점보다 조금 낮게. grow로 넓힌 정점은 세지 않는다.
func test_noryang_and_ronin_swords_follow_the_hand() -> void:
	for n: String in ["tsushima_ronin", "noryang_ninja"]:
		assert_int(_bound_in_packed(n, n)).override_failure_message(n).is_greater(300)
	assert_int(_bound_in_packed("myeong_ronin", "myeong_ronin", 0)).is_greater(300)  # 둘째 = 망토 자락
	assert_int(_bound_in_packed("noryang_lantern", "noryang_lantern", 0)).is_greater(300)
	assert_int(_bound_in_packed("noryang_lantern", "noryang_lantern", 1)).is_greater(3000)  # 등불은 왼손에


## tear (12-29 등불 무사): 손에 묶은 것과 몸을 잇는 세모만 빠지고, 손·아래팔과 잇는 것과 나머지는 남는다.
func test_tear_drops_only_triangles_between_the_held_thing_and_the_body() -> void:
	var sel := PackedByteArray([1, 1, 1, 0, 0, 0])  # 0~2 든 것, 3 치마(뼈 1), 4 손목(뼈 2), 5 몸(뼈 1)
	var bones := PackedInt32Array([0, 0, 0, 1, 2, 1])
	var weights := PackedFloat32Array([1, 1, 1, 1, 1, 1])
	var idx := PackedInt32Array([0, 1, 2, 1, 2, 3, 0, 1, 4, 3, 5, 5])
	var left := RigidWeapon.tear(idx, sel, bones, weights, PackedByteArray([1, 0, 1]))
	assert_array(Array(left)).is_equal([0, 1, 2, 0, 1, 4, 3, 5, 5])


## 12-29 쌍칼 조장: 왼칼 소품이 손에서 0.6 m 떨어져 떠 있었다 → 작업의 pos·rot대로, 두 칼자루가 같은 만큼 손 가까이.
func test_twin_blade_left_katana_sits_in_the_left_hand() -> void:
	var model: Node = auto_free((load("res://assets/live3d/ny_twin_blade/model.scn") as PackedScene).instantiate())
	var near := {}
	for att: BoneAttachment3D in model.find_children("*", "BoneAttachment3D", true, false):
		var mi := att.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != att:
			xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var best := INF
		for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			best = minf(best, (xf * v).length())
		near[att.bone_name] = best
	assert_float(near["RightHand"]).is_less(0.15)
	assert_float(near["LeftHand"]).is_less(0.15)
