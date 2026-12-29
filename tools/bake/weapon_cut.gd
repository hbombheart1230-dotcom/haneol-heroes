extends SceneTree
## 다른 적 모델이 든 무기를 오려 소품 장면으로 (12-13 빈손 정예 6종에 무기 붙이기, 크레딧 0).
## 무기는 굽기 작업의 "prop": {"shape": "glb", "path": <이 도구가 만든 .scn>, "bone": "RightHand"}로 손뼈에 붙인다.
##
##   dump: godot --headless --path . -s res://tools/bake/weapon_cut.gd -- dump <모델.glb> <이름>
##         → user://pts_<이름>.txt (정점 x y z 뼈:무게 …, 가공 모델 _dump_pts와 같은 꼴)
##   cut : godot --headless --path . -s res://tools/bake/weapon_cut.gd -- cut <모델.glb> <뼈> <캡슐 JSON> <출력.scn>
##         [mirror] — 메시 좌표를 좌우로 뒤집어 왼손용으로 (쌍칼: 오른손 칼을 거울로, 뼈는 LeftHand)
##         [island] — 상자 안에 온전히 든 덩어리(이어진 메시 조각)만: 손가락이 겹치는 활
##         [flat] — 원래 모델 그림(7MB)을 끌고 오지 않게 세모마다 한 색으로 작은 그림에 옮긴다 (게임에서 활은 100px 안팎)
##         캡슐 = RigidWeapon 꼴 [[x0,y0,z0,x1,y1,z1,r], …] (메시 좌표). 세 점이 모두 캡슐 안인 삼각형만 가져간다.
## 정점은 스킨의 바인드 포즈로 그 뼈의 좌표(미터)로 옮긴다 → 붙일 때 pos·rot 0이면 원래 모델과 같은 쥠새.
## 재질은 원래 모델 것 그대로 (색 바꾸지 않음).

const FLAT := 64  # flat 그림 한 변 (칸 하나 = 세모 하나)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var need := 3 if a.size() > 0 and String(a[0]) == "dump" else 5
	if a.size() < need:
		printerr("WEAPON-CUT 쓰기: dump <모델.glb> <이름> | cut <모델.glb> <뼈> <캡슐 JSON> <출력.scn> [mirror] [island] [flat]")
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
		quit(_cut(mi, String(a[2]), boxes, String(a[4]), a.slice(5)))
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


func _cut(mi: MeshInstance3D, bone: String, boxes: Array, out: String, flags: PackedStringArray = []) -> int:
	var mirror := flags.has("mirror")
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
	var isle := islands_inside(v, idx, boxes) if flags.has("island") else PackedByteArray()
	var pic: Image = _picture(mi) if flags.has("flat") else null
	var colors := PackedColorArray()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := 0
	for t in range(0, idx.size(), 3):
		var ok := true
		for j in 3:
			if isle[idx[t + j]] == 0 if not isle.is_empty() else not RigidWeapon.inside(v[idx[t + j]], boxes):
				ok = false
				break
		if not ok:
			continue
		tris += 1
		if pic:
			colors.append(_tri_color(pic, uv[idx[t]], uv[idx[t + 1]], uv[idx[t + 2]]))
		for jj in 3:
			var j: int = 2 - jj if mirror else jj  # 거울이면 감는 방향도 뒤집어 앞면 유지
			var i := idx[t + j]
			if not nrm.is_empty():
				st.set_normal((to_bone.basis * (flip * nrm[i])).normalized())
			if pic:
				st.set_uv(Vector2((tris - 1) % FLAT + 0.5, (tris - 1) / FLAT + 0.5) / FLAT)
			elif not uv.is_empty():
				st.set_uv(uv[i])
			st.add_vertex(to_bone * (flip * v[i]))
	if tris == 0:
		printerr("WEAPON-CUT 캡슐 안 삼각형 없음")
		return 1
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, _flat_material(colors) if pic else mi.get_active_material(0))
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


## 상자 안에 온전히 든 덩어리의 꼭짓점 = 1. 자리가 같은 꼭짓점은 이어진 것으로 본다 (UV 솔기).
static func islands_inside(v: PackedVector3Array, idx: PackedInt32Array, boxes: Array) -> PackedByteArray:
	var up := PackedInt32Array(range(v.size()))
	var at := {}
	for i in v.size():
		var k := Vector3i((v[i] * 100000.0).round())
		if at.has(k):
			up[_top(up, i)] = _top(up, at[k])
		else:
			at[k] = i
	for t in range(0, idx.size() - 2, 3):
		up[_top(up, idx[t + 1])] = _top(up, idx[t])
		up[_top(up, idx[t + 2])] = _top(up, idx[t])
	var out := PackedByteArray()
	out.resize(v.size())
	out.fill(1)
	for i in v.size():
		if not RigidWeapon.inside(v[i], boxes):
			out[_top(up, i)] = 0
	for i in v.size():
		out[i] = out[_top(up, i)]
	return out


static func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


func _picture(mi: MeshInstance3D) -> Image:
	var im := (mi.get_active_material(0) as BaseMaterial3D).albedo_texture.get_image()
	if im.is_compressed():
		im.decompress()
	return im


## 세모 안 일곱 점의 평균 색.
static func _tri_color(im: Image, a: Vector2, b: Vector2, c: Vector2) -> Color:
	var sum := Color(0, 0, 0, 0)
	var spots: Array[Vector3] = [Vector3(1, 1, 1), Vector3(4, 1, 1), Vector3(1, 4, 1), Vector3(1, 1, 4), Vector3(2, 2, 1), Vector3(1, 2, 2), Vector3(2, 1, 2)]
	for w in spots:
		var uv := (a * w.x + b * w.y + c * w.z) / (w.x + w.y + w.z)
		sum += im.get_pixel(posmod(int(uv.x * im.get_width()), im.get_width()), posmod(int(uv.y * im.get_height()), im.get_height()))
	return Color(sum.r, sum.g, sum.b, 7.0) / 7.0


static func _flat_material(colors: PackedColorArray) -> StandardMaterial3D:
	var im := Image.create(FLAT, FLAT, false, Image.FORMAT_RGB8)
	for i in mini(colors.size(), FLAT * FLAT):
		im.set_pixel(i % FLAT, i / FLAT, colors[i])
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	return m
