extends SceneTree
## 무기 휘어짐 재기 (12-13 '칼이 막 구부러짐'): 가공 모델(model.scn)의 무기 정점이 어느 뼈에 묶였는지와
## 동작마다 무기 모양이 얼마나 일그러지는지(점 사이 거리 변화, 무기 길이 대비 %)를 잰다. 그림 없이 (헤드리스).
## godot --headless --path . -s res://tools/live3d/weapon_bend.gd -- <live3d 설정 id (data/live3d/<id>.tres)>...
## 무기 정점 = 손·아래팔 뼈 무게 ≥ 0.2 이고 쉬는 자세에서 손목에서 키의 0.18배보다 먼 점 (손가락·팔뚝은 빠진다).
## 결과 줄: BEND <id> <손> verts=N hand_rigid=..% mean_hand_w=.. other=[뼈:무게합..] / CLIP <id> <손> <동작> warp=..% (최대 프레임 시각)

const SIDES := ["Right", "Left"]
const STEPS := 24
## 비지 않으면 무기 정점은 이 상자(RigidWeapon 모양) 안의 점 (손 가까이·무게 조건 대신).
var _boxes: Array = []


func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		_check(id)
	quit()


func _check(arg: String) -> void:
	var id := arg.get_slice("@", 0)
	var l := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
	_boxes = []
	if arg.contains("@"):  # 굽기 작업의 rigid 상자 = 무기 정점 (id@작업 이름)
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % arg.get_slice("@", 1)))
		_boxes = (job.get("rigid", {}) as Dictionary).get("boxes", [])
	elif not l.rigid.is_empty():
		_boxes = l.rigid.get("boxes", [])
	var model: Node = (load(l.model_path) as PackedScene).instantiate()
	root.add_child(model)
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sk_path := String(model.get_path_to(sk))
	sk.reset_bone_poses()
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var h := _height(sk)
	for side in SIDES:
		var hand := sk.find_bone(side + "Hand")
		var fore := sk.find_bone(side + "ForeArm")
		if hand < 0:
			print("BEND %s %s 손 뼈 없음 (%s)" % [id, side, sk.get_bone_name(0)])
			continue
		var pts := _weapon_points(sk, meshes, hand, fore, h)
		if pts.is_empty():
			print("BEND %s %s 무기 정점 없음" % [id, side])
			continue
		var rigid := 0
		var hw := 0.0
		var other := {}
		for p in pts:
			var w: Dictionary = p["w"]
			var wh := float(w.get(hand, 0.0))
			hw += wh
			if wh >= 0.98:
				rigid += 1
			for b in w:
				if b != hand:
					var bn := sk.get_bone_name(b)
					other[bn] = snappedf(float(other.get(bn, 0.0)) + float(w[b]), 0.1)
		var top := other.keys()
		top.sort_custom(func(x, y): return other[x] > other[y])
		var tops := []
		for k in top.slice(0, 4):
			tops.append("%s:%.0f" % [k, other[k]])
		print("BEND %s %s verts=%d hand_rigid=%d%% mean_hand_w=%.2f len=%.2fh other=%s" % [id, side, pts.size(),
			100 * rigid / pts.size(), hw / pts.size(), _span(pts, "rest") / h, tops])
		for c in l.clips:
			var key := String(c.get("key", ""))
			if key in ["idle", "hit", "death", "run"]:
				continue
			var anim := load(String(c["file"])) as Animation
			if anim == null:
				continue
			var worst := 0.0
			var at := 0.0
			for i in STEPS + 1:
				var t := float(c.get("start", 0.0)) + (float(c.get("end", anim.length)) - float(c.get("start", 0.0))) * i / STEPS
				_pose(sk, sk_path, anim, t)
				var warp := _warp(sk, pts)
				if warp > worst:
					worst = warp
					at = t
			print("CLIP %s %s %s %s warp=%.1f%% at=%.2fs" % [id, side, key, String(c["file"]).get_file().get_basename(), 100 * worst, at])
	model.queue_free()


func _height(sk: Skeleton3D) -> float:
	var lo := INF
	var hi := -INF
	for b in sk.get_bone_count():
		var y := sk.get_bone_global_rest(b).origin.y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return maxf(hi - lo, 0.001)


## 무기 정점 (부분 표본 ≤ 160): {v: 메시 공간 점, w: {뼈: 무게}, binds: [[뼈, 바인드 자세, 무게]], rest: 쉬는 자세 점}
func _weapon_points(sk: Skeleton3D, meshes: Array, hand: int, fore: int, h: float) -> Array:
	var wrist := sk.get_bone_global_rest(hand).origin
	var out: Array = []
	for mi: MeshInstance3D in meshes:
		var skin := mi.skin
		if mi.mesh == null or skin == null:
			continue
		var bind_bone := {}
		for i in skin.get_bind_count():
			var b := skin.get_bind_bone(i)
			if b < 0:
				b = sk.find_bone(skin.get_bind_name(i))
			bind_bone[i] = [b, skin.get_bind_pose(i)]
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if bones.is_empty():
				continue
			var per := bones.size() / verts.size()
			for v in verts.size():
				var w := {}
				var binds: Array = []
				for k in per:
					var wt := weights[v * per + k]
					if wt <= 0.0:
						continue
					var bb: Array = bind_bone[bones[v * per + k]]
					w[bb[0]] = float(w.get(bb[0], 0.0)) + wt
					binds.append([bb[0], bb[1], wt])
				var rest := _skin(sk, verts[v], binds, true)
				if not _boxes.is_empty():
					if not RigidWeapon.inside(verts[v], _boxes):
						continue
				elif float(w.get(hand, 0.0)) + float(w.get(fore, 0.0)) < 0.2 or rest.distance_to(wrist) < 0.18 * h:
					continue
				out.append({"v": verts[v], "w": w, "binds": binds, "rest": rest})
	if out.size() > 160:
		var step := out.size() / 160.0
		var pick: Array = []
		for i in 160:
			pick.append(out[int(i * step)])
		out = pick
	return out


## 지금 자세의 뼈 전역 변환 (_pose가 채움; 스켈레톤 갱신을 기다리지 않게 손으로 계산, strike_probe와 같은 길).
var _glob: Array = []


func _skin(sk: Skeleton3D, v: Vector3, binds: Array, rest: bool) -> Vector3:
	var p := Vector3.ZERO
	for b in binds:
		var g: Transform3D = sk.get_bone_global_rest(b[0]) if rest else _glob[b[0]]
		p += (g * (b[1] as Transform3D) * v) * float(b[2])
	return p


## 점 사이 거리 변화의 최대값 ÷ 무기 길이 (휘거나 늘거나 줄면 커진다; 굳은 무기는 0).
func _warp(sk: Skeleton3D, pts: Array) -> float:
	var now: Array = []
	for p in pts:
		now.append(_skin(sk, p["v"], p["binds"], false))
	var span := _span(pts, "rest")
	var worst := 0.0
	var n := pts.size()
	for i in range(0, n, 3):
		for j in range(i + 1, n, 5):
			var d0 := (pts[i]["rest"] as Vector3).distance_to(pts[j]["rest"])
			var d1 := (now[i] as Vector3).distance_to(now[j])
			worst = maxf(worst, absf(d1 - d0))
	return worst / maxf(span, 0.001)


func _span(pts: Array, field: String) -> float:
	var best := 0.0
	for i in range(0, pts.size(), 4):
		for j in range(i + 1, pts.size(), 4):
			best = maxf(best, (pts[i][field] as Vector3).distance_to(pts[j][field]))
	return best


func _pose(sk: Skeleton3D, path: String, anim: Animation, t: float) -> void:
	var local: Array = []
	for b in sk.get_bone_count():
		local.append(sk.get_bone_rest(b))
	for i in anim.get_track_count():
		var p := String(anim.track_get_path(i))
		if not p.begins_with(path + ":"):
			continue
		var b := sk.find_bone(p.get_slice(":", 1))
		if b < 0:
			continue
		var xf: Transform3D = local[b]
		match anim.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				xf.basis = Basis(anim.rotation_track_interpolate(i, t)).scaled(xf.basis.get_scale())
			Animation.TYPE_POSITION_3D:
				xf.origin = anim.position_track_interpolate(i, t)
		local[b] = xf
	_glob.resize(sk.get_bone_count())
	_glob.fill(null)
	for b in sk.get_bone_count():
		_glob_of(sk, local, b)


func _glob_of(sk: Skeleton3D, local: Array, b: int) -> Transform3D:
	if _glob[b] == null:
		var par := sk.get_bone_parent(b)
		_glob[b] = _glob_of(sk, local, par) * (local[b] as Transform3D) if par >= 0 else local[b]
	return _glob[b]
