extends SceneTree
## 동작 좌우 뒤집기 (12-22 와키 부채: 오른팔 베기 → 왼팔 부채 쓸기). 모델은 뒤집지 않는다 — 등에 진 군기·투구·문장은 제자리,
## 뼈의 움직임만 반대쪽 뼈로 옮긴다: 쉬는 자세에서 돌아간 만큼(온몸 좌표)을 거울에 비춰 짝 뼈의 쉬는 자세에 얹는다.
## godot --headless --path . -s res://tools/live3d/mirror_clip.gd -- <모델 .scn> <출력 폴더> <뼈> <점 x:y:z> <동작 .res>=<새 이름>[+시작초:길이초] …
## +시작:길이 = 되풀이 동작(처음 자세 = 끝 자세)을 그 시각부터 이어 돌려 새 처음으로 (예고가 부채를 앞에서 뒤로 크게 당기며 시작하게).
## 출력: <폴더>/<새 이름>.res, 줄 MIRROR(만든 것), TIP <동작> <초> 앞 <몸 기준 앞으로 뻗음> 속도 (점이 어디로 얼마나 가나, 맞닿음 시각 고르기).

const STEP := 1.0 / 30.0

var skel: Skeleton3D
var pair := PackedInt32Array()
var axis := Vector3.RIGHT


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var model := (load(a[0]) as PackedScene).instantiate()
	root.add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	DirAccess.make_dir_recursive_absolute(a[1])
	var bone := a[2]
	var p := a[3].split(":")
	var point := Vector3(float(p[0]), float(p[1]), float(p[2]))
	_pairs()
	for spec in a.slice(4):
		var src_path := spec.get_slice("=", 0)
		var src := load(src_path) as Animation
		var name := spec.get_slice("=", 1).get_slice("+", 0)
		var turn := spec.get_slice("+", 1).split(":") if spec.contains("+") else PackedStringArray(["0", str(src.length)])
		var hip := skel.find_bone("Hips")
		print("LOOP %s 처음·끝 엉덩이 차 %.2f" % [name, pose(src, 0.0)[hip].origin.distance_to(pose(src, src.length)[hip].origin)])
		var out := mirror(src, float(turn[0]), float(turn[1]))
		_report(src_path.get_file() + " 원래", src, bone, point)
		_report(name, out, bone, point)
		var err := ResourceSaver.save(out, "%s/%s.res" % [a[1], name], ResourceSaver.FLAG_COMPRESS)
		print("MIRROR %s → %s err %d 길이 %.3f 트랙 %d" % [src_path.get_file(), name, err, out.length, out.get_track_count()])
	quit()


## 짝 뼈 (Left↔Right, 없으면 자기). 거울 축 = 쉬는 자세의 오른손 → 왼손에서 가장 큰 축.
func _pairs() -> void:
	pair.resize(skel.get_bone_count())
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		var m := n.replace("Left", "Right") if n.contains("Left") else n.replace("Right", "Left")
		var j := skel.find_bone(m)
		pair[i] = j if j >= 0 else i
	var d := skel.get_bone_global_rest(skel.find_bone("LeftHand")).origin - skel.get_bone_global_rest(skel.find_bone("RightHand")).origin
	var k := d.abs().max_axis_index()
	axis = Vector3.ZERO
	axis[k] = 1.0
	print("AXIS %s 손 사이 %s 뼈 %d" % [axis, d, skel.get_bone_count()])


func _reflect(v: Vector3) -> Vector3:
	return v - axis * 2.0 * v.dot(axis)


## 회전을 거울에 비춤: M R M.
func _reflect_basis(b: Basis) -> Basis:
	var m := Basis(_reflect(Vector3.RIGHT), _reflect(Vector3.UP), _reflect(Vector3.BACK))
	return m * b * m


## 시각 t의 온몸 자세 (뼈마다 뼈대 좌표 Transform3D).
func pose(anim: Animation, t: float) -> Array[Transform3D]:
	var local: Array[Transform3D] = []
	for i in skel.get_bone_count():
		local.append(skel.get_bone_rest(i))
	for k in anim.get_track_count():
		var b := skel.find_bone(String(anim.track_get_path(k).get_concatenated_subnames()))
		if b < 0:
			continue
		match anim.track_get_type(k):
			Animation.TYPE_ROTATION_3D:
				local[b].basis = Basis(anim.rotation_track_interpolate(k, t)).scaled(local[b].basis.get_scale())
			Animation.TYPE_POSITION_3D:
				local[b].origin = anim.position_track_interpolate(k, t)
	var g: Array[Transform3D] = []
	for i in skel.get_bone_count():
		var par := skel.get_bone_parent(i)
		g.append(local[i] if par < 0 else g[par] * local[i])
	return g


func mirror(src: Animation, from_t: float = 0.0, length: float = -1.0) -> Animation:
	var out := Animation.new()
	out.length = length if length > 0.0 else src.length
	out.loop_mode = src.loop_mode
	var prefix := String(src.track_get_path(0).get_concatenated_names())
	var rot := PackedInt32Array()
	var moves := {}  # 뿌리 쪽 뼈의 자리 트랙 (Hips)
	for i in skel.get_bone_count():
		var path := NodePath("%s:%s" % [prefix, skel.get_bone_name(i)])
		var r := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(r, path)
		rot.append(r)
		if skel.get_bone_parent(i) < 0 or skel.get_bone_name(i) == "Hips":
			moves[i] = out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(moves[i], path)
	var n := maxi(ceili(out.length / STEP), 1)
	for s in n + 1:
		var t := minf(s * STEP, out.length)
		var at := from_t + t
		var g := pose(src, at if at <= src.length else fposmod(at, src.length))
		var ng: Array[Transform3D] = []
		for i in skel.get_bone_count():
			var from := pair[i]
			var delta := g[from].basis.orthonormalized() * skel.get_bone_global_rest(from).basis.orthonormalized().inverse()
			var basis := _reflect_basis(delta) * skel.get_bone_global_rest(i).basis.orthonormalized()
			var par := skel.get_bone_parent(i)
			var origin: Vector3
			if moves.has(i):
				origin = skel.get_bone_global_rest(i).origin + _reflect(g[from].origin - skel.get_bone_global_rest(from).origin)
			else:
				origin = ng[par] * skel.get_bone_rest(i).origin
			ng.append(Transform3D(basis, origin))
			var loc := ng[i] if par < 0 else ng[par].affine_inverse() * ng[i]
			out.rotation_track_insert_key(rot[i], t, loc.basis.get_rotation_quaternion())
			if moves.has(i):
				out.position_track_insert_key(moves[i], t, loc.origin)
	return out


func _report(label: String, anim: Animation, bone: String, point: Vector3) -> void:
	var b := skel.find_bone(bone)
	var hips := skel.find_bone("Hips")
	var last := Vector3.INF
	var t := 0.0
	while t <= anim.length + 0.001:
		var g := pose(anim, t)
		var p := g[b] * point - g[hips].origin
		if last != Vector3.INF:
			print("TIP %s %.3f 자리 %.1f %.1f %.1f 속도 %.1f" % [label, t, p.x, p.y, p.z, p.distance_to(last) / STEP])
		last = p
		t += STEP
