extends SceneTree
## 손에 든 물건의 자리 (12-23 와키 부채): 손뼈에 묶인 꼭짓점 가운데 그 색(색상 범위)인 것만 골라 뼈 좌표로 가운데·가장 먼 점을 잰다.
## '손에서 가장 먼 점'만 쓰면 망토·소매 끝이 잡혔다 (오른손 칼끝, 왼손 부채 둘 다).
## godot --headless --path . -s res://tools/live3d/held_point.gd -- <모델 .scn> <뼈> <색상 최소> <색상 최대> [채도 최소=0.35]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var model := (load(a[0]) as PackedScene).instantiate()
	root.add_child(model)
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var h0 := float(a[2])
	var h1 := float(a[3])
	var smin := float(a[4]) if a.size() > 4 else 0.35
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skin := mi.skin
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if bones.is_empty() or skin == null:
				continue
			var per := bones.size() / v.size()
			var bind := -1
			for i in skin.get_bind_count():
				var n := String(skin.get_bind_name(i))
				if n == a[1] or (n == "" and skel.get_bone_name(skin.get_bind_bone(i)) == a[1]):
					bind = i
			var mat := mi.get_active_material(s) as BaseMaterial3D
			var img := mat.albedo_texture.get_image() if mat and mat.albedo_texture else null
			if img and img.is_compressed():
				img.decompress()
			var sum := Vector3.ZERO
			var far := Vector3.ZERO
			var far_any := Vector3.ZERO
			var n_col := 0
			var n_all := 0
			for i in v.size():
				var ww := 0.0
				for k in per:
					if bones[i * per + k] == bind:
						ww += w[i * per + k]
				if ww < 0.5:
					continue
				var p := skin.get_bind_pose(bind) * v[i]
				n_all += 1
				if p.length() > far_any.length():
					far_any = p
				if img == null:
					continue
				var c := img.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * img.get_width()), 0, img.get_width() - 1),
					clampi(int(fposmod(uv[i].y, 1.0) * img.get_height()), 0, img.get_height() - 1))
				if c.h >= h0 and c.h <= h1 and c.s >= smin and c.v > 0.45:
					n_col += 1
					sum += p
					if p.length() > far.length():
						far = p
			print("HELD %s 표면 %d 묶임 %d 색 %d 가운데 %s 먼점 %s (색 안 가림 %s)" % [mi.name, s, n_all, n_col, sum / maxf(n_col, 1), far, far_any])
	quit()
