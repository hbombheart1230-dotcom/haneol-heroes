extends SceneTree
## 칼끝 찾기 (BladeTrailData.heroes 의 tip): 영웅 모델마다 손뼈에 60% 넘게 묶인 꼭짓점을 스킨 묶음 자세로 뼈 좌표에 옮겨 가장 먼 것.
## godot --headless --path . -s res://tools/shots/blade_tip_probe.gd [-- 영웅 id …] (없으면 순신·광개토; 사임당 붓 12-16)
## HH_TIP_ALL=1 = 손뼈만이 아니라 모든 뼈 (무기가 따로 뼈에 묶인 대장, 12-20). 줄 끝 rest = 묶음 자세 모델 좌표 (몸에서 먼 것이 무기 끝).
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
			var bones: Array = names if OS.get_environment("HH_TIP_ALL") == "1" else ["RightHand", "LeftHand"]
			for hand in bones:
				var hb := sk.find_bone(hand)
				if hb < 0: continue
				var bind := -1
				for b in skin.get_bind_count():
					var bn := String(skin.get_bind_name(b))
					if bn == "" : bn = sk.get_bone_name(skin.get_bind_bone(b))
					if bn == hand: bind = b
				var hand_rest := sk.get_bone_global_rest(hb)
				var best := Vector3.ZERO; var bd := 0.0; var cnt := 0; var rest := Vector3.ZERO; var pts: Array = []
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
						if dd > bd: bd = dd; best = lp; rest = v[i]
						pts.append(lp)
				if cnt == 0 and bones.size() > 2: continue
				var far2 := best  # 반대 끝 (긴 자루 무기: far가 자루 끝이면 이쪽이 날 끝)
				for q: Vector3 in pts:
					if q.distance_to(best) > far2.distance_to(best): far2 = q
				print(id, " ", hand, " verts=", cnt, " far=", best, " dist=", bd, " far2=", far2, " hand_rest=", hand_rest.origin, " (bone-local) rest=", rest)
	quit()
