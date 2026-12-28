extends GdUnitTestSuite
## 12-29 이만주: 칼과 한 그물이던 오른쪽 치마 갑옷의 구멍을 왼쪽 갑옷의 거울 복사로, 빈 칼 뒷면을 거꾸로 감은 복사로 메운다 (MeshPatch).


func _tri(bone_a: int) -> Node3D:
	var root := Node3D.new()
	var skel := Skeleton3D.new()
	root.add_child(skel)
	var skin := Skin.new()
	for n in ["LeftUpLeg", "RightUpLeg"]:
		skel.add_bone(n)
		skin.add_named_bind(n, Transform3D.IDENTITY)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.2, 0, 0), Vector3(0.3, 0, 0), Vector3(0.2, 0.1, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_BONES] = PackedInt32Array([bone_a, 0, 0, 0, bone_a, 0, 0, 0, bone_a, 0, 0, 0])
	a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	(mi.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.skin = skin
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return auto_free(root)


func _arrays(root: Node3D) -> Array:
	return (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)


func test_mirror_copies_to_the_other_side_and_the_other_bone_once() -> void:
	var root := _tri(0)
	var cfg := [{"boxes": [[-1, -1, -1, 1, 1, 1]], "bone": "LeftUpLeg", "mirror": 0.0, "inset": 0.01}]
	assert_int(MeshPatch.apply(root, cfg)).is_equal(1)
	assert_int(MeshPatch.apply(root, cfg)).is_equal(0)
	var a := _arrays(root)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	assert_int(v.size()).is_equal(6)
	for i in range(3, 6):
		assert_float(v[i].x).is_between(-0.291, -0.189)
		assert_int(a[Mesh.ARRAY_BONES][i * 4]).is_equal(1)


func test_back_side_keeps_place_and_turns_the_normal() -> void:
	var root := _tri(0)
	assert_int(MeshPatch.apply(root, [{"boxes": [[-1, -1, -1, 1, 1, 1]], "bone": "LeftUpLeg"}])).is_equal(1)
	var a := _arrays(root)
	assert_float((a[Mesh.ARRAY_NORMAL][3] as Vector3).z).is_less(-0.9)
	assert_int(a[Mesh.ARRAY_BONES][12]).is_equal(0)


func test_other_bones_are_left_alone() -> void:
	assert_int(MeshPatch.apply(_tri(1), [{"boxes": [[-1, -1, -1, 1, 1, 1]], "bone": "LeftUpLeg", "mirror": 0.0}])).is_equal(0)


func test_limanju_model_is_patched() -> void:
	var model: Node = auto_free((load("res://assets/live3d/four_garrisons_chief/model.scn") as PackedScene).instantiate())
	assert_bool(model.has_meta(MeshPatch.DONE)).is_true()
