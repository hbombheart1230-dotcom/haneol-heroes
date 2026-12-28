extends GdUnitTestSuite
## 12-29 명량 쌍칼 검객: 보이는 주먹·칼자루가 허리뼈에 100%, 허리 천이 손뼈에 묶여 팔을 들면 갑옷이 부채꼴로 늘어나던 것 (ArmRebind).

const MODEL := "res://assets/live3d/myeong_shadow/model.scn"
const Check := preload("res://tools/live3d/arm_bind_check.gd")


func _mesh() -> MeshInstance3D:
	var model: Node = auto_free((load(MODEL) as PackedScene).instantiate())
	assert_bool(model.has_meta(ArmRebind.DONE)).is_true()
	return model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


## 꼭짓점마다 가장 무거운 묶음의 갈래 (Check.LEFT·RIGHT·BODY·LEG·OTHER).
func _kinds(mi: MeshInstance3D) -> PackedInt32Array:
	var skel := mi.get_node(mi.skeleton) as Skeleton3D
	var a := mi.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / n
	var of := PackedInt32Array()
	for i in mi.skin.get_bind_count():
		of.append(Check.kind(skel, skel.find_bone(String(mi.skin.get_bind_name(i)))))
	var out := PackedInt32Array()
	for i in n:
		var best := i * per
		for j in range(i * per, i * per + per):
			if w[j] > w[best]:
				best = j
		out.append(of[bones[best]])
	return out


func test_twin_blade_fists_and_the_sword_follow_the_hand_bones() -> void:
	var mi := _mesh()
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var kinds := _kinds(mi)
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/myeong_shadow.json"))
	for arm: Dictionary in job["arm_rebind"]["arms"]:
		var want: int = Check.LEFT if arm["side"] == "Left" else Check.RIGHT
		var right := 0
		var all := 0
		for i in v.size():
			if RigidWeapon.inside(v[i], arm["hand"]):
				all += 1
				right += 1 if kinds[i] == want else 0
		assert_int(all).is_greater(300)
		assert_float(float(right) / all).override_failure_message(arm["side"]).is_greater(0.9)  # 나머지 = 몸 쪽 구멍을 메운 복사


func test_no_triangle_stretches_from_an_arm_to_the_hips_or_legs() -> void:
	var mi := _mesh()
	var kinds := _kinds(mi)
	var idx: PackedInt32Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var bad := 0
	for t in range(0, idx.size() - 2, 3):
		var arm := false
		var low := false
		for k in 3:
			var g := kinds[idx[t + k]]
			arm = arm or g == Check.LEFT or g == Check.RIGHT
			low = low or g == Check.BODY or g == Check.LEG
		bad += 1 if arm and low else 0
	assert_int(bad).is_equal(0)


func test_applying_twice_changes_nothing() -> void:
	var model: Node = auto_free((load(MODEL) as PackedScene).instantiate())
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var before := mi.mesh
	assert_int(int(ArmRebind.apply(model, {"arms": []})["arm"])).is_equal(0)
	assert_object(mi.mesh).is_same(before)


## 치켜든 칼이 칸 위에서 잘리지 않게 칸만 1.5배 (화면에 그리는 크기 = 칸 px / 카메라 폭은 그대로).
func test_wider_cell_keeps_the_drawn_size() -> void:
	var d := load("res://data/live3d/myeong_shadow.tres") as Live3DHeroData
	assert_float(d.room).is_equal(1.5)
	var rig: Node = auto_free(load("res://scripts/art/live3d/live3d_rig.gd").new())
	add_child(rig)
	rig.setup(d, {})
	var per_m := d.frame * d.render_scale / d.ortho_size
	assert_float(rig.viewport.size.x / rig._cam.size).is_equal_approx(per_m, 0.5)
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * 1.5))
	rig.widen(1.0)  # 다시 쓸 때도 늘 넓은 칸
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * 1.5))
	rig.widen(1.6)
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * 1.6))
