extends SceneTree
## GLB 삼각형 줄이기 (2026-12-07, Meshy 자동 뼈대 한도 38만 삼각형·100MB): Blender 없이 Godot 안의 meshoptimizer(ImporterMesh.generate_lods)로.
## 원본 GLB를 GLTFState로 읽고 → 메시마다 LOD를 만들어 목표 비율 이하 중 가장 촘촘한 단계를 고르고 → 안 쓰는 정점을 빼 새 배열로 → 새 GLB로 씀.
## UV·재질·텍스처는 그대로 (정점을 지우지 않고 고르기만 함). 원본 파일은 건드리지 않는다.
## godot --headless --path . -s res://tools/art/decimate_glb.gd -- <원본.glb> <결과.glb> <목표 삼각형 수> [jpeg]
## jpeg: 텍스처를 JPEG(품질 0.92)로 — Meshy data URI 100MB(base64 = 파일 × 1.33)에 걸릴 때만.


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3:
		push_error("usage: -- <in.glb> <out.glb> <target_tris>")
		quit(2)
		return
	quit(run(a[0], a[1], int(a[2]), a.size() > 3 and a[3] == "jpeg"))


static func tri_count(st: GLTFState) -> int:
	var n := 0
	for gm in st.get_meshes():
		var im: ImporterMesh = gm.mesh
		for s in im.get_surface_count():
			var arr := im.get_surface_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			n += (idx.size() if not idx.is_empty() else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


static func run(src: String, dst: String, target: int, jpeg: bool = false) -> int:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(src, st) != OK:
		push_error("read failed: " + src)
		return 1
	var before := tri_count(st)
	var ratio := minf(1.0, float(target) / maxf(before, 1.0))
	print("[decimate] %s tris %d target %d ratio %.3f" % [src.get_file(), before, target, ratio])
	if ratio >= 1.0:
		return 0 if doc.write_to_filesystem(st, dst) == OK else 1
	for gm in st.get_meshes():
		gm.mesh = _reduce(gm.mesh, ratio)
	var after := tri_count(st)
	print("[decimate] after %d" % after)
	var scene := doc.generate_scene(st)
	var out_doc := GLTFDocument.new()
	if jpeg:
		out_doc.image_format = "JPEG"
		out_doc.lossy_quality = 0.92
	var out_st := GLTFState.new()
	if out_doc.append_from_scene(scene, out_st) != OK or out_doc.write_to_filesystem(out_st, dst) != OK:
		push_error("write failed: " + dst)
		return 1
	scene.free()
	print("[decimate] wrote %s (%d tris)" % [dst, after])
	return 0 if after <= target else 3


## 메시 하나: 면마다 LOD를 만들고, 원래 삼각형 × ratio 이하인 단계 중 가장 촘촘한 것을 골라 정점을 줄인 새 메시로.
static func _reduce(im: ImporterMesh, ratio: float) -> ImporterMesh:
	im.generate_lods(60.0, 25.0, [])
	var out := ImporterMesh.new()
	out.set_name(im.get_name())
	for s in im.get_surface_count():
		var arr := im.get_surface_arrays(s)
		var base: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var want := int(base.size() * ratio)
		var pick := base
		for l in im.get_surface_lod_count(s):
			var li := im.get_surface_lod_indices(s, l)
			if li.size() <= want and li.size() >= 3:
				pick = li
				break
		if pick.size() > want:  # 마지막 단계도 목표보다 크면 그 중 가장 작은 것
			for l in im.get_surface_lod_count(s):
				var li2 := im.get_surface_lod_indices(s, l)
				if li2.size() < pick.size() and li2.size() >= 3:
					pick = li2
		out.add_surface(im.get_surface_primitive_type(s), _compact(arr, pick), [], {}, im.get_surface_material(s), im.get_surface_name(s))
	return out


## 고른 인덱스만 쓰도록 정점 배열을 줄이고 번호를 다시 매긴다.
static func _compact(arr: Array, idx: PackedInt32Array) -> Array:
	var remap := {}
	var order := PackedInt32Array()
	var new_idx := PackedInt32Array()
	new_idx.resize(idx.size())
	for i in idx.size():
		var v := idx[i]
		if not remap.has(v):
			remap[v] = order.size()
			order.append(v)
		new_idx[i] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		var src = arr[k]
		if src == null or k == Mesh.ARRAY_INDEX:
			continue
		var per := 1
		var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if src.size() != n and n > 0 and src.size() % n == 0:
			per = src.size() / n  # 탄젠트(4)·뼈(4) 같은 묶음 배열
		var dst = src.duplicate()
		dst.resize(order.size() * per)
		for j in order.size():
			for c in per:
				dst[j * per + c] = src[order[j] * per + c]
		out[k] = dst
	out[Mesh.ARRAY_INDEX] = new_idx
	return out
