extends GdUnitTestSuite
## 12-29 명량 창병·노량 졸병: 손에 묶여 판자처럼 늘어나던 살·바지를 모델에서 고친 뒤 모든 동작을 다시 구웠다.
## 묻힌 머리 세우기(ArmRebind "head"), 뼈를 안 적은 뒷면 복사(MeshPatch), 치는 칸과 공격 칸 크기.

const GRUNTS := {"myeong_ashigaru": 384, "noryang_ashigaru": 288}


## 목 아래 덤 뼈까지 든 작은 뼈대와 세모 하나.
func _model() -> Node3D:
	var root := Node3D.new()
	var skel := Skeleton3D.new()
	root.add_child(skel)
	var skin := Skin.new()
	for n: String in ["Hips", "Head", "Bone_036"]:
		var b := skel.add_bone(n)
		if b > 0:
			skel.set_bone_parent(b, b - 1)
		skin.add_named_bind(n, Transform3D.IDENTITY)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 1.4, 0), Vector3(0.1, 1.4, 0), Vector3(0, 1.5, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_BONES] = PackedInt32Array([1, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0])
	a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	(mi.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.skin = skin
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return auto_free(root)


func test_head_and_its_helper_bones_tip_back_around_the_neck() -> void:
	var root := _model()
	ArmRebind.apply(root, {"arms": [], "head": {"at": [0, 1.2, 0], "pitch": 90}})
	var skin := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).skin
	for i in [1, 2]:
		assert_vector(skin.get_bind_pose(i) * Vector3(0, 1.2, 0)).is_equal_approx(Vector3(0, 1.2, 0), Vector3.ONE * 0.001)
		assert_vector(skin.get_bind_pose(i) * Vector3(0, 1.2, 0.1)).is_equal_approx(Vector3(0, 1.3, 0), Vector3.ONE * 0.001)  # 얼굴(+Z)이 위로
	assert_that(skin.get_bind_pose(0)).is_equal(Transform3D.IDENTITY)


func test_back_sides_without_a_bone_cover_every_bone() -> void:
	assert_int(MeshPatch.apply(_model(), [{"boxes": [[-1, -1, -1, 2, 2, 2]]}])).is_equal(1)


func test_both_grunts_strike_on_the_fifth_cell_of_a_wide_sheet() -> void:
	for id: String in GRUNTS:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_int(e.attack.strike_cell).is_equal(4)
		assert_int(e.attack.peak_cell).is_equal(2)
		var s := e.sprite_sheet as SpriteSheetSet
		var i := s.anim_names.find("attack")
		assert_int(s.cell_sizes[i]).is_equal(GRUNTS[id])
		assert_int(s.strike_frames[i]).is_equal(4)
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))
		assert_bool(job.has("arm_rebind")).is_true()


func test_both_grunts_have_a_trusted_planted_foot_stride() -> void:
	for id: String in GRUNTS:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(StrideTable.get_default().contact_of(e.sprite_sheet)).is_greater(0.0)
