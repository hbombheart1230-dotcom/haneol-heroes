extends SceneTree
## 칼끝 찾기 (BladeTrailData.heroes 의 tip): 영웅 모델마다 손뼈에 60% 넘게 묶인 꼭짓점을 스킨 묶음 자세로 뼈 좌표에 옮겨 가장 먼 것.
## godot --headless --path . -s res://tools/shots/blade_tip_probe.gd [-- 영웅 id …] (없으면 순신·광개토; 사임당 붓 12-16)
func _initialize() -> void:
	var ids: Array = OS.get_cmdline_user_args() if not OS.get_cmdline_user_args().is_empty() else ["yi_sun_sin", "gwanggaeto"]
	for id in ids:
		var d: Resource = load("res://data/live3d/%s.tres" % id)
		var m: Node3D = (load(d.model_path) as PackedScene).instantiate()
		root.add_child(m)
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var names := []
		for i in sk.get_bone_count():
			names.append(sk.get_bone_name(i))
		print(id, " bones: ", names)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var mesh := (mi as MeshInstance3D).mesh
			var skin := (mi as MeshInstance3D).skin
			for hand in ["RightHand", "LeftHand"]:
				var hb := sk.find_bone(hand)
				if hb < 0: continue
				var bind := -1
				for b in skin.get_bind_count():
					var bn := String(skin.get_bind_name(b))
					if bn == "" : bn = sk.get_bone_name(skin.get_bind_bone(b))
					if bn == hand: bind = b
				var hand_rest := sk.get_bone_global_rest(hb)
				var best := Vector3.ZERO; var bd := 0.0; var cnt := 0
				for s in mesh.get_surface_count():
					var arr := mesh.surface_get_arrays(s)
					var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
					var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
					var per: int = bo.size() / maxi(v.size(), 1)
					for i in v.size():
						var ww := 0.0
						for j in per:
							if bo[i*per+j] == bind: ww += w[i*per+j]
						if ww < 0.6: continue
						cnt += 1
						var lp := skin.get_bind_pose(bind) * v[i]
						var dd := lp.length()
						if dd > bd: bd = dd; best = lp
				print(id, " ", hand, " verts=", cnt, " far=", best, " dist=", bd, " hand_rest=", hand_rest.origin, " (bone-local)")
	quit()
