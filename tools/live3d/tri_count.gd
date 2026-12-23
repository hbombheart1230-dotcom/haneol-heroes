extends SceneTree
## 실시간 3D 모델마다 세모 수 (S20 조각 수 50~68만, 12-23). godot --headless --path . -s res://tools/live3d/tri_count.gd
## 줄: TRI 세모 꼭짓점 LOD수 뼈 모델 ← 쓰는 적들


func _init() -> void:
	var users := {}
	for f in DirAccess.get_files_at("res://data/live3d"):
		if f.ends_with(".tres"):
			var d := load("res://data/live3d/" + f) as Live3DHeroData
			if d:
				users.get_or_add(d.model_path, []).append("%s(%d×%.1f)" % [f.get_basename(), int(d.frame), d.render_scale])
	for path: String in users:
		var ps := load(path) as PackedScene
		if ps == null:
			print("TRI 못 읽음 ", path)
			continue
		var n := ps.instantiate()
		var tri := 0
		var vert := 0
		var lods := 0
		var bones := 0
		for m: Node in n.find_children("*", "", true, false) + [n]:
			if m is MeshInstance3D and m.mesh:
				for s in m.mesh.get_surface_count():
					var a: Array = m.mesh.surface_get_arrays(s)
					var idx: Variant = a[Mesh.ARRAY_INDEX]
					vert += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					tri += ((idx as PackedInt32Array).size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
					if m.mesh is ArrayMesh:
						var raw: Dictionary = RenderingServer.mesh_get_surface(m.mesh.get_rid(), s)
						lods += (raw.get("lods", []) as Array).size()
			if m is Skeleton3D:
				bones += m.get_bone_count()
		print("TRI %7d %7d %2d %3d %s ← %s" % [tri, vert, lods, bones, path.get_base_dir().get_file(), ", ".join(PackedStringArray(users[path]))])
		n.free()
	quit()
