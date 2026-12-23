extends SceneTree
## 그림 자리(UV)가 잘게 갈라져 그냥은 안 줄어드는 3D 몸을, 무늬를 버리지 않고 줄이기 (12-23, 소다·다람쥐 정예 등). 두 걸음:
##   1) 이 도구: 갈라진 꼭짓점을 자리로 잇고(등진 면끼리는 따로) 줄인 뒤, 새 그림 자리를 편다 (엔진 lightmap_unwrap = xatlas)
##      → <out>/<모델>.scn (새 model.scn) + <out>/<모델>.bin (원래·새 그물, 다음 걸음용)
##   2) tools/live3d/rebake_albedo.py: 원래 겉면의 색을 새 그림 자리에 옮겨 <모델>/albedo.png를 만든다
##      (그물이 여럿이면 <out>/<모델>.<그물>.bin → <모델>/<그물>_albedo.png)
## godot --headless --path . -s res://tools/live3d/rebake_prep.gd -- <out> <그림 크기 px> <모델=목표 세모> [모델=목표 …]
## 줄: PREP <모델> 세모 전 후 꼭짓점 이은 뒤 단계들

const Decimate := preload("res://tools/art/decimate_glb.gd")
## 같은 자리라도 법선이 이보다 더 벌어지면 다른 면 (얇은 천의 앞뒤를 평균 내면 빛이 뒤집힌다).
const SAME_SIDE := 0.2


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	for x in a.slice(2):
		_one(a[0], int(a[1]), x.get_slice("=", 0), int(x.get_slice("=", 1)))
	quit()


func _one(out: String, px: int, name: String, target: int) -> void:
	var model: Node3D = (load(_source(name)) as PackedScene).instantiate()
	var list := model.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.owner == model)
	var total := 0
	for mi: MeshInstance3D in list:
		if mi.mesh.get_surface_count() != 1:
			print("PREP %s %s 면 묶음 %d: 하나짜리만 지원" % [name, mi.name, mi.mesh.get_surface_count()])
			return
		total += (mi.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	for mi: MeshInstance3D in list:  # 그물이 여럿이면 (말 + 기수) 저마다 제 몫만큼 줄이고 저마다 새 그림
		var share := (mi.mesh as ArrayMesh).surface_get_array_index_len(0) / 3.0 / total
		_mesh(out, px, name, mi, roundi(target * share), list.size() > 1)
	model.scene_file_path = ""
	var ps := PackedScene.new()
	ps.pack(model)
	ResourceSaver.save(ps, "%s/%s.scn" % [out, name], ResourceSaver.FLAG_COMPRESS)
	model.free()


func _mesh(out: String, px: int, name: String, mi: MeshInstance3D, target: int, many: bool) -> void:
	var src := mi.mesh as ArrayMesh
	var tag := name + ("." + String(mi.name).to_lower() if many else "")
	var old := src.surface_get_arrays(0)
	var flags := src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var joined := weld(old)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, joined, [], {}, null, "", flags)
	im.generate_lods(60.0, 25.0, [])
	var pick: PackedInt32Array = joined[Mesh.ARRAY_INDEX]
	var steps := [pick.size() / 3]
	for l in im.get_surface_lod_count(0):
		var li := im.get_surface_lod_indices(0, l)
		steps.append(li.size() / 3)
		if absf(log(li.size() / 3.0 / target)) < absf(log(pick.size() / 3.0 / target)):
			pick = li
	var small := ArrayMesh.new()
	small.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Decimate._compact(joined, pick), [], {}, flags)
	small.surface_set_material(0, src.surface_get_material(0))
	var texel := sqrt(_area(small.surface_get_arrays(0))) / (px * 0.72)
	var err := small.lightmap_unwrap(Transform3D.IDENTITY, texel)
	var arr := small.surface_get_arrays(0)
	arr[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV2]
	arr[Mesh.ARRAY_TEX_UV2] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var done := ArrayMesh.new()
	done.resource_name = src.resource_name
	done.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, small.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	var mat := src.surface_get_material(0)
	if many:  # 그림을 다른 몸과 나눠 쓰던 것: 이 몸만의 새 그림 (모델 폴더의 <그물>_albedo.png, 아직 없어도 자리만 적는다)
		mat = mat.duplicate()
		var tex := CompressedTexture2D.new()
		tex.take_over_path("res://assets/live3d/%s/%s_albedo.png" % [name, String(mi.name).to_lower()])
		(mat as BaseMaterial3D).albedo_texture = tex
	done.surface_set_material(0, mat)
	done.surface_set_name(0, src.surface_get_name(0))
	mi.mesh = done
	_dump("%s/%s.bin" % [out, tag], [old, arr])
	print("PREP %s 세모 %d → %d · 꼭짓점 %d → 이음 %d → %d · 펴기 %s · 단계 %s · 그림 %s" % [tag, old[Mesh.ARRAY_INDEX].size() / 3, arr[Mesh.ARRAY_INDEX].size() / 3,
		old[Mesh.ARRAY_VERTEX].size(), joined[Mesh.ARRAY_VERTEX].size(), arr[Mesh.ARRAY_VERTEX].size(), error_string(err), steps, (src.surface_get_material(0) as BaseMaterial3D).albedo_texture.resource_path])


## 원래 몸이 따로 있으면 (assets/live3d_full) 그것으로.
static func _source(name: String) -> String:
	var full := "res://assets/live3d_full/%s.scn" % name
	return full if ResourceLoader.exists(full) else "res://assets/live3d/%s/model.scn" % name


## 같은 자리 꼭짓점을 하나로 (그림 자리는 무시, 등진 면끼리는 따로). 법선은 평균, 뼈 무게는 첫 것.
static func weld(arr: Array) -> Array:
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var box := AABB(pos[0], Vector3.ZERO)
	for p in pos:
		box = box.expand(p)
	var q := 40000.0 / box.get_longest_axis_size()
	var at := {}  # 자리 → 대표 꼭짓점들
	var to := PackedInt32Array()
	to.resize(pos.size())
	var sum := nor.duplicate()
	for i in pos.size():
		var key := Vector3i(((pos[i] - box.position) * q).round())
		var hit := -1
		for j: int in at.get(key, []):
			if nor[j].dot(nor[i]) > SAME_SIDE:
				hit = j
				break
		if hit < 0:
			hit = i
			at.get_or_add(key, []).append(i)
		else:
			sum[hit] += nor[i]
		to[i] = hit
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tri := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var a := to[idx[i]]
		var b := to[idx[i + 1]]
		var c := to[idx[i + 2]]
		if a != b and b != c and a != c:
			tri.append_array([a, b, c])
	for i in sum.size():
		sum[i] = sum[i].normalized()
	var made := arr.duplicate()
	made[Mesh.ARRAY_NORMAL] = sum
	made[Mesh.ARRAY_TANGENT] = null
	return Decimate._compact(made, tri)


static func _area(arr: Array) -> float:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var s := 0.0
	for i in range(0, idx.size(), 3):
		s += (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length() * 0.5
	return s


## 그물마다: 꼭짓점 수·번호 수(int32) + 자리·법선(float32×3)·그림 자리(float32×2) + 번호(int32).
static func _dump(path: String, list: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	for arr: Array in list:
		f.store_32(arr[Mesh.ARRAY_VERTEX].size())
		f.store_32(arr[Mesh.ARRAY_INDEX].size())
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			f.store_buffer(arr[k].to_byte_array())
	f.close()
