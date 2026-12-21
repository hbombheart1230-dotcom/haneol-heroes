extends RefCounted
## 기마 적 말 뼈 더하기·다시 묶기 (horse_mount_pose.gd의 짝, 12-21). 굽기 작업 "live3d_horse"를 읽는다.
## 지금 모델: 말 몸통·다리·목·꼬리·기수 다리가 모두 기수 Hips 하나에 100% (rigid 상자). 그 꼭짓점만 다시 나눈다:
##   다리 상자 안 + 높이 섞기(blend) → 가까운 다리 마디들 (거리⁴ 역수로 섞어 관절이 찢어지지 않게), 나머지 몫은 Hips.
##   목·꼬리: z 문턱(from, width, dir)에서 섞어 → 가까운 사슬 마디들. 나머지는 Hips (= 말 몸통, 기수와 함께 흔들림).
## 기수 윗몸(Hips 아닌 뼈에 묶인 꼭짓점)은 손대지 않는다 — 활·창 손뼈 묶기(12-16)도 그대로.
## 더한 뼈는 모두 뿌리 뼈 ("Horse_<이름>"): 쉬는 자세 = X·T(관절), 묶음 = T(−관절) (X = 메시 → 뼈대 공간).

const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const PREFIX := "Horse_"


## 메시 공간 → 뼈대 공간 (모든 뼈에서 쉬는 전역 자세 × 묶음이 같은 값). Hips로 잰다.
static func mesh_to_skel(skel: Skeleton3D, skin: Skin) -> Transform3D:
	var hb := RigidWeapon.bind_index(skin, skel, "Hips")
	return skel.get_bone_global_rest(skel.find_bone("Hips")) * skin.get_bind_pose(hb)


## 뼈 더하기 + 꼭짓점 다시 묶기. 돌려줌: {"x": X, "anchor": 엉덩이 메시 좌표, "moved": 다시 묶은 꼭짓점 수}.
static func apply(model: Node, c: Dictionary) -> Dictionary:
	var out := {"moved": 0}
	var parts := Pose.part_names(c)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.skin == null or skel == null or not (mi.mesh is ArrayMesh):
			continue
		var skin := mi.skin.duplicate() as Skin
		var x := mesh_to_skel(skel, skin)
		out["x"] = x
		out["anchor"] = x.affine_inverse() * skel.get_bone_global_rest(skel.find_bone("Hips")).origin
		var binds := {}  # 부분 이름 → 묶음 번호
		for p: String in parts:
			var j := Pose.part_joint(c, p)
			var b := skel.find_bone(PREFIX + p)
			if b < 0:
				b = skel.add_bone(PREFIX + p)
			var rest := x * Transform3D(Basis.IDENTITY, j)
			skel.set_bone_rest(b, rest)
			skel.set_bone_pose(b, rest)
			var bi := RigidWeapon.bind_index(skin, skel, PREFIX + p)
			if bi < 0:
				skin.add_named_bind(PREFIX + p, Transform3D(Basis.IDENTITY, -j))
				bi = skin.get_bind_count() - 1
			binds[p] = bi
		var hb := RigidWeapon.bind_index(skin, skel, "Hips")
		mi.mesh = _reskin(mi.mesh as ArrayMesh, c, binds, hb, out)
		mi.skin = skin
	return out


static func _reskin(src: ArrayMesh, c: Dictionary, binds: Dictionary, hb: int, out: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(verts.size(), 1)
		for i in verts.size():
			if not _on_hips(bones, weights, i, per, hb):
				continue
			var w := weights_for(verts[i], c)
			if w.is_empty():
				continue
			var pairs: Array = []  # [묶음, 몫]
			var rest := 1.0
			for p: String in w:
				pairs.append([binds[p], float(w[p])])
				rest -= float(w[p])
			if rest > 0.0001:
				pairs.append([hb, rest])
			pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
			pairs = pairs.slice(0, per)
			var sum := 0.0
			for q: Array in pairs:
				sum += float(q[1])
			for j in per:
				bones[i * per + j] = int(pairs[j][0]) if j < pairs.size() else 0
				weights[i * per + j] = float(pairs[j][1]) / sum if j < pairs.size() else 0.0
			out["moved"] = int(out["moved"]) + 1
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		var fmt := src.surface_get_format(s)
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 0
		m.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, flags)
		m.surface_set_material(s, src.surface_get_material(s))
	return m


static func _on_hips(bones: PackedInt32Array, weights: PackedFloat32Array, i: int, per: int, hb: int) -> bool:
	for j in per:
		if bones[i * per + j] == hb and weights[i * per + j] >= 0.999:
			return true
	return false


## 몸통에 묶인 꼭짓점 하나의 새 몫 {부분 이름: 몫} (비면 그대로 Hips). 파이썬 미리보기와 같은 규칙.
static func weights_for(p: Vector3, c: Dictionary) -> Dictionary:
	var out := {}
	var leg_sum := 0.0
	for leg: Dictionary in c["legs"]:
		var side := 1.0 if float(leg["x"]) >= 0.0 else -1.0
		var box: Array = leg["box"]
		var bl: Array = leg["blend"]
		if (1.0 if p.x >= 0.0 else -1.0) != side or p.z < float(box[0]) or p.z > float(box[1]) or p.y > float(bl[1]):
			continue
		var wl := clampf((float(bl[1]) - p.y) / (float(bl[1]) - float(bl[0])), 0.0, 1.0)
		if wl <= 0.0:
			continue
		var js := Pose.leg_joints(leg)
		_spread(out, p, js, range(js.size() - 1).map(func(i: int) -> String: return "%s%d" % [leg["name"], i]), wl, 0.005)
		leg_sum += wl
	if leg_sum > 0.0:
		return out
	for ch: Dictionary in c["chains"]:
		var m := clampf(float(ch["dir"]) * (p.z - float(ch["from"])) / float(ch["width"]), 0.0, 1.0)
		if m <= 0.0 or p.y <= float(ch["min_y"]):
			continue
		_spread(out, p, Pose.chain_joints(ch), ch["bones"], m, 0.01)
	return out


## 몫 total을 마디들에 거리⁴ 역수로 나눠 더한다 (마디 i = 관절 i → i+1).
static func _spread(out: Dictionary, p: Vector3, js: Array, names: Array, total: float, floor_d: float) -> void:
	var inv: Array = []
	var sum := 0.0
	for i in names.size():
		var d := maxf(seg_dist(p, js[i], js[i + 1]), floor_d)
		var v := 1.0 / (d * d * d * d)
		inv.append(v)
		sum += v
	for i in names.size():
		out[String(names[i])] = float(out.get(String(names[i]), 0.0)) + total * float(inv[i]) / sum


static func seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)
