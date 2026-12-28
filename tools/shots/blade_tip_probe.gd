extends SceneTree
## 칼끝 찾기 (BladeTrailData.heroes 의 tip): 영웅 모델마다 손뼈에 60% 넘게 묶인 꼭짓점을 스킨 묶음 자세로 뼈 좌표에 옮겨 가장 먼 것.
## godot --headless --path . -s res://tools/shots/blade_tip_probe.gd [-- 영웅 id …] (없으면 순신·광개토; 사임당 붓 12-16)
## HH_TIP_ALL=1 = 손뼈만이 아니라 모든 뼈 (무기가 따로 뼈에 묶인 대장, 12-20). 줄 끝 rest = 묶음 자세 모델 좌표 (몸에서 먼 것이 무기 끝).
func _initialize() -> void:
	if OS.get_environment("HH_ANGLE") == "1" or OS.get_cmdline_user_args().has("angle"):  # 33 칼바람: 평타 세 동작을 0.12초 안에 돌릴 때 칼끝의 각도 (몸 앞 0도, + = 몸의 왼쪽), 1/60초마다
		_angles()
		quit()
		return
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


## HH_ANGLE=1: 칼바람이 쓰는 attack·attack2·attack3를 실제 박자표로 0.12초 돌린 칼끝 각도표.
func _angles() -> void:
	var d: Resource = load("res://data/live3d/yi_sun_sin.tres")
	var m: Node3D = (load(d.model_path) as PackedScene).instantiate()
	root.add_child(m)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hb := sk.find_bone("RightHand")
	sk.reset_bone_poses()
	sk.clear_bones_global_pose_override()
	var tip := Vector3(-30.68, 128.73, 7.69)  # data/vfx/blade_trail.tres yi_sun_sin
	var foot := sk.get_bone_global_rest(sk.find_bone("RightToeBase")).origin - sk.get_bone_global_rest(sk.find_bone("RightFoot")).origin
	var fwd := Vector3(foot.x, 0.0, foot.z).normalized()
	var left := Vector3.UP.cross(fwd)
	print("[angle] toe fwd=", fwd, " model +Z, right hand rest at ", (sk.global_transform * sk.get_bone_global_rest(hb)).origin - m.global_position)
	fwd = Vector3(0, 0, 1)
	left = Vector3.UP.cross(fwd)
	for c: Dictionary in d.clips:
		if not String(c.get("key", "")) in ["attack", "attack2", "attack3"]:
			continue
		var src := load(String(c["file"])) as Animation
		print("[angle] track0=", src.track_get_path(0), " bones=", sk.get_bone_count(), " b0=", sk.get_bone_name(0), " hit=", _bone_of(sk, src.track_get_path(0)))
		var line := ""
		for f in 14:  # 0 ~ 0.217초 (칼바람은 0.12초까지만 쓴다)
			var g := float(f) / 60.0
			var st := ClipSlicer.beat_source(g, c["beats"])
			for t in src.get_track_count():  # 뼈 자세를 직접 놓는다 (이 모델은 AnimationPlayer 경로가 맞지 않아 직접)
				var bi := _bone_of(sk, src.track_get_path(t))
				if bi < 0:
					continue
				match src.track_get_type(t):
					Animation.TYPE_ROTATION_3D:
						sk.set_bone_pose_rotation(bi, src.rotation_track_interpolate(t, st))
					Animation.TYPE_POSITION_3D:
						if bi != 0:
							sk.set_bone_pose_position(bi, src.position_track_interpolate(t, st))
			sk.force_update_all_bone_transforms()
			var pos := (sk.global_transform * sk.get_bone_global_pose(hb)) * tip
			var rel := pos - m.global_position
			line += " %d:%.0f(r%.0f)" % [roundi(g * 1000.0), rad_to_deg(atan2(rel.dot(left), rel.dot(fwd))), Vector2(rel.dot(fwd), rel.dot(left)).length()]
		print("[angle] ", c["key"], line)


static func _bone_of(sk: Skeleton3D, path: NodePath) -> int:
	var n := String(path.get_concatenated_subnames())
	if n == "":
		n = String(path).get_slice(":", 1)
	var bi := sk.find_bone(n)
	if bi >= 0:
		return bi
	for i in sk.get_bone_count():  # 접두어(mixamorig 등)만 다른 이름
		var bn := sk.get_bone_name(i)
		if n.ends_with(bn) or bn.ends_with(n):
			return i
	return -1
