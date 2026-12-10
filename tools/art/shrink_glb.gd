extends SceneTree
## 큰 .glb를 면·텍스처만 줄여 다시 쓰기 (Meshy 웹에 올릴 10MB 안쪽 파일). 엔진 기본 기능만 씀:
## ImporterMesh.generate_lods(meshoptimizer)의 단계 가운데 목표 면 수 이하인 가장 촘촘한 것을 고른다.
##
## 쓰기: godot --headless --path . -s res://tools/art/shrink_glb.gd -- --in=<파일> --out=<파일> [--tris=60000] [--tex=1024]
##       [--cut=0.048]  (발밑 받침 떼기: 키의 이 비율보다 아래 면을 버림)
##       [--grass=0.15] (받침 위 풀 떼기: 키의 이 비율보다 아래는 두 다리 둘레만 남김)


func _initialize() -> void:
	var opt := {"tris": "60000", "tex": "1024", "cut": "0", "grass": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var err := shrink(opt["in"], opt["out"], int(opt["tris"]), int(opt["tex"]), float(opt["cut"]), float(opt["grass"]))
	quit(0 if err == OK else 1)


func shrink(src: String, dst: String, tris: int, tex: int, cut: float, grass: float = 0.0) -> Error:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(src, state)
	if err != OK:
		printerr("[shrink] 읽기 실패 %s: %d" % [src, err])
		return err
	var scene := doc.generate_scene(state)
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	if found.size() != 1 or (found[0] as MeshInstance3D).mesh.get_surface_count() != 1:
		printerr("[shrink] 메시 하나·면 묶음 하나만 지원: %s" % src)
		return ERR_UNAVAILABLE
	var mi := found[0] as MeshInstance3D
	var mat := mi.mesh.surface_get_material(0) as BaseMaterial3D
	var arrays := mi.mesh.surface_get_arrays(0)
	var before := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var picked := _pick(arrays, tris)
	var kept := _cut_bottom(arrays[Mesh.ARRAY_VERTEX], picked, cut)
	if grass > 0.0:
		kept = _cut_around_legs(arrays[Mesh.ARRAY_VERTEX], kept, grass)
	arrays[Mesh.ARRAY_INDEX] = kept
	_compact(arrays)
	var small := ArrayMesh.new()
	small.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	small.surface_set_material(0, _small_material(mat, tex))
	mi.mesh = small
	var out_state := GLTFState.new()
	var out_doc := GLTFDocument.new()
	out_doc.image_format = "JPEG"
	out_doc.lossy_quality = 0.85
	err = out_doc.append_from_scene(scene, out_state)
	if err == OK:
		err = out_doc.write_to_filesystem(out_state, dst)
	scene.free()
	var after := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("[shrink] %s 면 %d → %d (받침 떼기 전 %d), %s" % [src.get_file(), before, after, picked.size() / 3, error_string(err)])
	return err


## 발밑 받침 떼기: 키의 cut 비율보다 아래에 가운데가 있는 면을 버린다 (0 = 안 자름).
func _cut_bottom(verts: PackedVector3Array, idx: PackedInt32Array, cut: float) -> PackedInt32Array:
	if cut <= 0.0:
		return idx
	var lo := INF
	var hi := -INF
	for v in verts:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var line := lo + (hi - lo) * cut
	var kept := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if (verts[idx[t]].y + verts[idx[t + 1]].y + verts[idx[t + 2]].y) / 3.0 >= line:
			kept.append_array(idx.slice(t, t + 3))
	return kept


## 받침 위 풀 떼기: 낮은 곳(키의 under 비율 아래)은 두 다리 둘레만 남긴다 (색으로는 풀이 다 안 걸러진다).
## 다리 자리 = 바로 위 띠(키의 4%)의 꼭짓점을 좌우 둘로 나눈 가운데. 발은 앞으로 뻗으므로 반지름은 키의 9%.
func _cut_around_legs(verts: PackedVector3Array, idx: PackedInt32Array, under: float) -> PackedInt32Array:
	var lo := INF
	var hi := -INF
	for v in verts:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var line := lo + (hi - lo) * under
	var shins: Array[Vector2] = []
	var mid := 0.0
	for v in verts:
		if v.y >= line and v.y < line + (hi - lo) * 0.04:
			shins.append(Vector2(v.x, v.z))
			mid += v.x
	if shins.is_empty():
		return idx
	mid /= shins.size()
	var feet := [Vector2.ZERO, Vector2.ZERO]
	var count := [0, 0]
	for p in shins:
		var side := 0 if p.x < mid else 1
		feet[side] += p
		count[side] += 1
	for side in 2:
		feet[side] /= maxi(count[side], 1)
	var reach := (hi - lo) * 0.09
	var kept := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var c := (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
		var at := Vector2(c.x, c.z)
		if c.y >= line or at.distance_to(feet[0]) <= reach or at.distance_to(feet[1]) <= reach:
			kept.append_array(idx.slice(i, i + 3))
	return kept


## 목표 면 수 이하인 가장 촘촘한 LOD (없으면 가장 성긴 것).
func _pick(arrays: Array, tris: int) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(60.0, 25.0, [])
	var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in im.get_surface_lod_count(0):
		if best.size() / 3 <= tris:
			break
		var lod := im.get_surface_lod_indices(0, i)
		print("[shrink]   단계 %d: %d 면" % [i, lod.size() / 3])
		best = lod
	return best


## 안 쓰는 꼭짓점을 빼서 파일을 줄인다.
func _compact(arrays: Array) -> void:
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var remap := PackedInt32Array()
	remap.resize(count)
	remap.fill(-1)
	var order := PackedInt32Array()
	for k in idx.size():
		var v := idx[k]
		if remap[v] < 0:
			remap[v] = order.size()
			order.append(v)
		idx[k] = remap[v]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for v in order:
		verts.append(arrays[Mesh.ARRAY_VERTEX][v])
		normals.append(arrays[Mesh.ARRAY_NORMAL][v])
		uvs.append(arrays[Mesh.ARRAY_TEX_UV][v])
	for i in Mesh.ARRAY_MAX:
		arrays[i] = null
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx


## 바탕색 그림만 남긴 재질 (굽기는 수묵 후처리라 거칠기·법선 지도는 안 쓴다).
func _small_material(mat: BaseMaterial3D, tex: int) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	if mat == null:
		return out
	out.albedo_color = mat.albedo_color
	if mat.albedo_texture:
		var img := mat.albedo_texture.get_image()
		if img.is_compressed():
			img.decompress()
		if img.get_width() > tex or img.get_height() > tex:
			img.resize(tex, tex, Image.INTERPOLATE_LANCZOS)
		out.albedo_texture = ImageTexture.create_from_image(img)
	return out
