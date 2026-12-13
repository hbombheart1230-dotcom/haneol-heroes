extends SceneTree
## 다른 적 모델이 든 무기를 오려 소품 장면으로 (12-13 빈손 정예 6종에 무기 붙이기, 크레딧 0).
## 무기는 굽기 작업의 "prop": {"shape": "glb", "path": <이 도구가 만든 .scn>, "bone": "RightHand"}로 손뼈에 붙인다.
##
##   dump: godot --headless --path . -s res://tools/bake/weapon_cut.gd -- dump <모델.glb> <이름>
##         → user://pts_<이름>.txt (정점 x y z 뼈:무게 …, 가공 모델 _dump_pts와 같은 꼴)
##   cut : godot --headless --path . -s res://tools/bake/weapon_cut.gd -- cut <모델.glb> <뼈> <캡슐 JSON> <출력.scn>
##         [mirror] — 메시 좌표를 좌우로 뒤집어 왼손용으로 (쌍칼: 오른손 칼을 거울로, 뼈는 LeftHand)
##         캡슐 = RigidWeapon 꼴 [[x0,y0,z0,x1,y1,z1,r], …] (메시 좌표). 세 점이 모두 캡슐 안인 삼각형만 가져간다.
## 정점은 스킨의 바인드 포즈로 그 뼈의 좌표(미터)로 옮긴다 → 붙일 때 pos·rot 0이면 원래 모델과 같은 쥠새.
## 재질은 원래 모델 것 그대로 (색 바꾸지 않음).


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var need := 3 if a.size() > 0 and String(a[0]) == "dump" else 5
	if a.size() < need:
		printerr("WEAPON-CUT 쓰기: dump <모델.glb> <이름> | cut <모델.glb> <뼈> <캡슐 JSON> <출력.scn> [mirror]")
		quit(1)
		return
	var mi := _mesh(String(a[1]))
	if mi == null:
		printerr("WEAPON-CUT 메시 없음 ", a[1])
		quit(1)
		return
	if String(a[0]) == "dump":
		_dump(mi, String(a[2]))
	else:
		var boxes = JSON.parse_string(String(a[3]))
		if not boxes is Array or (boxes as Array).is_empty():
			printerr("WEAPON-CUT 캡슐 JSON을 읽지 못함 ", a[3])
			quit(1)
			return
		quit(_cut(mi, String(a[2]), boxes, String(a[4]), a.size() > 5 and String(a[5]) == "mirror"))
		return
	quit()


func _mesh(path: String) -> MeshInstance3D:
	var model: Node = (load(path) as PackedScene).instantiate()
	root.add_child(model)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).skin != null:
			return n
	return null


func _dump(mi: MeshInstance3D, tag: String) -> void:
	var f := FileAccess.open("user://pts_%s.txt" % tag, FileAccess.WRITE)
	var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bo.size() / v.size()
	for k in v.size():
		var line := "%.3f %.3f %.3f" % [v[k].x, v[k].y, v[k].z]
		for j in per:
			if w[k * per + j] > 0.05:
				line += " %s:%.2f" % [String(mi.skin.get_bind_name(bo[k * per + j])), w[k * per + j]]
		f.store_line(line)
	f.close()
	print("WEAPON-DUMP ", ProjectSettings.globalize_path("user://pts_%s.txt" % tag), " n=", v.size())


func _cut(mi: MeshInstance3D, bone: String, boxes: Array, out: String, mirror := false) -> int:
	var bind := RigidWeapon.bind_index(mi.skin, null, bone)
	if bind < 0:
		printerr("WEAPON-CUT 뼈 없음 ", bone)
		return 1
	var to_bone: Transform3D = mi.skin.get_bind_pose(bind)
	var unit := to_bone.basis.get_scale().x  # cm 뼈대(바인드 ×100)면 미터로 되돌린다 → 소품은 늘 미터 (cm 뼈대에 붙일 땐 prop scale 100)
	if unit <= 0.0001:
		printerr("WEAPON-CUT 바인드 포즈 크기가 0")
		return 1
	to_bone = Transform3D(to_bone.basis / unit, to_bone.origin / unit)
	var flip := Basis.from_scale(Vector3(-1, 1, 1)) if mirror else Basis.IDENTITY
	var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := 0
	for t in range(0, idx.size(), 3):
		var ok := true
		for j in 3:
			if not RigidWeapon.inside(v[idx[t + j]], boxes):
				ok = false
				break
		if not ok:
			continue
		tris += 1
		for jj in 3:
			var j: int = 2 - jj if mirror else jj  # 거울이면 감는 방향도 뒤집어 앞면 유지
			var i := idx[t + j]
			if not nrm.is_empty():
				st.set_normal((to_bone.basis * (flip * nrm[i])).normalized())
			if not uv.is_empty():
				st.set_uv(uv[i])
			st.add_vertex(to_bone * (flip * v[i]))
	if tris == 0:
		printerr("WEAPON-CUT 캡슐 안 삼각형 없음")
		return 1
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, mi.get_active_material(0))
	var node := Node3D.new()
	node.name = out.get_file().get_basename()
	var m := MeshInstance3D.new()
	m.name = "Weapon"
	m.mesh = mesh
	node.add_child(m)
	m.owner = node
	var ps := PackedScene.new()
	ps.pack(node)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	var err := ResourceSaver.save(ps, out)
	print("WEAPON-CUT ", out, " tris=", tris, " verts=", mesh.surface_get_array_len(0), " save=", err)
	node.free()
	return err
