extends SceneTree
## 실시간 3D 모델의 세모를 줄인다 (S20 필살 멈칫 12-23: 정예 다람쥐 둘 + 짐승이 함께 서면 한 틀에 60만 — 몸 하나가 19~38만).
## 화면에서 320px 안팎인 몸이라, 처음부터 2만이던 정예들과 같은 수로 맞춘다. 뼈대·무게·UV·재질·면 순서는 그대로, 모양은 meshoptimizer(ImporterMesh)로.
## 줄인 것과 원래 것을 게임과 같은 리그·사진기로 나란히 찍어 판을 만들고, 실루엣과 색이 얼마나 다른지 적는다.
## 창 모드: godot --path . -s res://tools/live3d/decimate_models.gd -- <out 폴더> <목표 세모> <이보다 많은 것만> [모델+모델…]
## 결과: <out>/scn/<모델>.scn (assets/live3d/<모델>/model.scn에 덮어 쓴다), <out>/board_N.png. 줄: DECI

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const CELL := 200
const PER := 8
const OFF_MAX := 0.045  ## 겉이 이보다 더 어긋나면 덜 줄인다 (몸 넓이의 몫)
const POSES := [["idle", Vector2.DOWN, 0.2], ["idle", Vector2.RIGHT, 0.2], ["run", Vector2(-1, 1), 0.25], ["attack", Vector2.DOWN, 0.5], ["attack", Vector2.LEFT, 0.8]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var target := int(a[1])
	var least := int(a[2])
	var only := Array(a[3].split("+")) if a.size() > 3 else []
	DirAccess.make_dir_recursive_absolute(out + "/scn")
	var users := {}
	for f in DirAccess.get_files_at("res://data/live3d"):
		var d := load("res://data/live3d/" + f) as Live3DHeroData if f.ends_with(".tres") else null
		if d and not users.has(d.model_path):
			users[d.model_path] = d
	var sheet: Image = null
	var row := 0
	var n := 0
	for path: String in users:
		var id := path.get_base_dir().get_file()
		if not only.is_empty() and not only.has(id):
			continue
		var was := (load(path) as PackedScene).instantiate() as Node3D
		var before := _tris(was)
		if before < least:
			was.free()
			continue
		var first: Array = await _shots(users[path], was)
		var now: Node3D
		var second: Array
		var off := 0.0
		var tone := 0.0
		for k: float in [1.0, 1.7, 3.0]:  # 겉이 어긋나면 덜 줄인다
			now = (load(path) as PackedScene).instantiate() as Node3D
			for m: Node in [now] + now.find_children("*", "MeshInstance3D", true, false):
				if m is MeshInstance3D and m.mesh is ArrayMesh:
					m.mesh = reduce(m.mesh, minf(target * k / before, 1.0))
			second = await _shots(users[path], now.duplicate())
			off = 0.0
			tone = 0.0
			for i in POSES.size():
				var r := _differ(first[i], second[i])
				off = maxf(off, r.x)
				tone = maxf(tone, r.y)
			print("  %s ×%.1f 세모 %d 실루엣 %.2f%% 색 %.1f" % [id, k, _tris(now), off * 100.0, tone])
			if off <= OFF_MAX:
				break
		var after := _tris(now)
		var pack := PackedScene.new()
		pack.pack(now)
		var file := "%s/scn/%s.scn" % [out, id]
		ResourceSaver.save(pack, file, ResourceSaver.FLAG_COMPRESS)
		var uid := ResourceLoader.get_resource_uid(path)
		if uid != -1:
			ResourceSaver.set_uid(file, uid)
		if sheet == null:
			sheet = Image.create(CELL * POSES.size() * 2, CELL * PER, false, Image.FORMAT_RGBA8)
			sheet.fill(Color(0.9, 0.88, 0.83))
			row = 0
		var shots: Array = [first, second]
		for k in POSES.size():
			var pair: Array = [shots[0][k], shots[1][k]]
			for j in 2:
				var im: Image = pair[j].duplicate()
				im.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
				sheet.blend_rect(im, Rect2i(0, 0, CELL, CELL), Vector2i((k * 2 + j) * CELL, row * CELL))
		print("DECI %s 세모 %d → %d · 꼭짓점 %d · 실루엣 다름 %.2f%% · 색 %.1f/255 · %d → %d KB · 판 %d 줄 %d" % [id, before, after, _verts(load(file)), off * 100.0, tone,
			FileAccess.get_file_as_bytes(path).size() / 1024, FileAccess.get_file_as_bytes(file).size() / 1024, n, row])
		row += 1
		if row == PER:
			sheet.save_png("%s/board_%d.png" % [out, n])
			n += 1
			sheet = null
	if sheet:
		sheet.save_png("%s/board_%d.png" % [out, n])
	quit()


static func _tris(n: Node) -> int:
	var t := 0
	for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.mesh:
			t += m.mesh.get_faces().size() / 3
	return t


static func _verts(ps: PackedScene) -> int:
	var n := ps.instantiate()
	var t := 0
	for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.mesh is ArrayMesh:
			for s in m.mesh.get_surface_count():
				t += m.mesh.surface_get_array_len(s)
	n.free()
	return t


## 면마다 목표 비율에 가장 가까운 단계를 골라, 안 쓰는 꼭짓점을 뺀 새 메시로.
static func reduce(mesh: ArrayMesh, ratio: float) -> ArrayMesh:
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		im.add_surface(mesh.surface_get_primitive_type(s), weld(mesh.surface_get_arrays(s)), [], {}, mesh.surface_get_material(s), mesh.surface_get_name(s),
			mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	im.generate_lods(60.0, 25.0, [])
	var out := ArrayMesh.new()
	out.resource_name = mesh.resource_name
	for s in mesh.get_surface_count():
		var arr := im.get_surface_arrays(s)
		var pick: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var want := pick.size() * ratio
		for l in im.get_surface_lod_count(s):
			var li := im.get_surface_lod_indices(s, l)
			if li.size() >= want * 0.8 and li.size() < pick.size():
				pick = li
		var keep := mesh.surface_get_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), _compact(arr, pick), [], {}, keep)
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	return out


## 같은 자리·같은 그림 자리인데 갈라진 꼭짓점을 하나로 (법선만 달라 갈라진 모델은 이어진 면이 없어 줄지 않는다). 법선은 평균.
static func weld(arr: Array) -> Array:
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: Variant = arr[Mesh.ARRAY_TEX_UV]
	var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var box := AABB(pos[0], Vector3.ZERO)
	for p in pos:
		box = box.expand(p)
	var q := 40000.0 / maxf(box.get_longest_axis_size(), 0.000001)
	var first := {}
	var to := PackedInt32Array()
	to.resize(pos.size())
	var sum := nor.duplicate()
	for i in pos.size():
		var key := [Vector3i(((pos[i] - box.position) * q).round()), Vector2i(((uv as PackedVector2Array)[i] * 4096.0).round()) if uv != null else Vector2i.ZERO]
		var at: int = first.get(key, -1)
		if at < 0:
			first[key] = i
			at = i
		else:
			sum[at] += nor[i]
		to[i] = at
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pos.size()))
	var out := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var a := to[idx[i]]
		var b := to[idx[i + 1]]
		var c := to[idx[i + 2]]
		if a != b and b != c and a != c:
			out.append_array([a, b, c])
	for i in sum.size():
		sum[i] = sum[i].normalized()
	var made := arr.duplicate()
	made[Mesh.ARRAY_NORMAL] = sum
	return _compact(made, out)


static func _compact(arr: Array, idx: PackedInt32Array) -> Array:
	return preload("res://tools/art/decimate_glb.gd")._compact(arr, idx)


func _shots(d: Live3DHeroData, model: Node3D) -> Array:
	var rig: Node = Rig.new()
	root.add_child(rig)
	var e := load("res://data/enemies/%s.tres" % d.resource_path.get_file().get_basename()) as EnemyData if ResourceLoader.exists("res://data/enemies/%s.tres" % d.resource_path.get_file().get_basename()) else null
	rig.setup(d, EnemySprite3D.durations(e.sprite_sheet, d) if e and e.sprite_sheet else {}, model)
	var out := []
	for p: Array in POSES:
		rig._yaw = Rig.target_yaw(p[1])
		rig._place()
		rig.play_body(p[0], true, p[2], 0.0)
		for i in 4:
			await RenderingServer.frame_post_draw
		var im: Image = rig.texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.append(im)
	rig.queue_free()
	return out


## (겉이 어긋난 넓이 ÷ 몸 넓이, 겹친 곳의 색 차이 평균).
static func _differ(a: Image, b: Image) -> Vector2:
	var body := 0
	var off := 0
	var tone := 0.0
	var both := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			body += int(p.a > 0.5)
			off += int((p.a > 0.5) != (q.a > 0.5))
			if p.a > 0.5 and q.a > 0.5:
				both += 1
				tone += (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) / 3.0
	return Vector2(float(off) / maxi(body, 1), tone * 255.0 / maxi(both, 1))
