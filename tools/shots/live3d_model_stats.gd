extends SceneTree
## 실시간 3D 적 모델 수치 (12-15 품질 분석): assets/live3d/<폴더>마다 삼각형·정점·면 묶음·재질·뼈·동작·알베도 크기.
## godot --headless --path . -s res://tools/shots/live3d_model_stats.gd -- <출력 txt>
## 줄: [m] 폴더 tris verts surfaces mats bones bone0 anims_in_scene anim_files albedo


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://model_stats.txt"
	var lines: PackedStringArray = []
	var dir := DirAccess.open("res://assets/live3d")
	for f in dir.get_directories():
		var p := "res://assets/live3d/%s/model.scn" % f
		if not ResourceLoader.exists(p):
			continue
		var node: Node = (load(p) as PackedScene).instantiate()
		var tris := 0
		var verts := 0
		var surf := 0
		var mats := {}
		for m in node.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				surf += 1
				var arr := mi.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				verts += v.size()
				tris += (idx.size() if idx.size() > 0 else v.size()) / 3
				var mat := mi.get_active_material(i)
				if mat:
					mats[mat.get_instance_id()] = mat
		var bones := 0
		var b0 := ""
		var sk := node.find_children("*", "Skeleton3D", true, false)
		if not sk.is_empty():
			var s := sk[0] as Skeleton3D
			bones = s.get_bone_count()
			b0 = "%s/%s/%s" % [s.get_bone_name(0), s.get_bone_name(mini(1, bones - 1)), s.get_bone_name(mini(5, bones - 1))]
		var ap := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var na := ap.get_animation_list().size() if ap else 0
		var nf := 0
		var ad := DirAccess.open("res://assets/live3d/%s/anims" % f)
		if ad:
			for g in ad.get_files():
				if g.ends_with(".res") or g.ends_with(".tres"):
					nf += 1
		var alb := "-"
		if ResourceLoader.exists("res://assets/live3d/%s/albedo.png" % f):
			var t := load("res://assets/live3d/%s/albedo.png" % f) as Texture2D
			alb = "%dx%d" % [t.get_width(), t.get_height()]
		var mat_kind := ""
		for m in mats.values():
			mat_kind += (m as Material).get_class().replace("Material", "") + ","
		var line := "[m] %s tris=%d verts=%d surfaces=%d mats=%d(%s) bones=%d bone0=%s anims_scene=%d anim_files=%d albedo=%s" % [
			f, tris, verts, surf, mats.size(), mat_kind, bones, b0, na, nf, alb]
		print(line)
		lines.append(line)
		node.free()
	var fa := FileAccess.open(out, FileAccess.WRITE)
	if fa:
		fa.store_string("\n".join(lines) + "\n")
	quit()
