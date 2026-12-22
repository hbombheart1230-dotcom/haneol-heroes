extends RefCounted
## 기마 4종 말 얹기 (12-22 사용자 OK '4군6진 말 몸+질주 빌리는 안'): 말에서 내린 기수 3D 모델에 4군6진 기마병의 말 몸을 붙인다.
## 말 몸 = 4군6진 가공 모델(assets/live3d/fg_rider/model.scn, horse_mount.gd 결과)에서 4군6진 기수를 잘라 낸 나머지 (원래 텍스처 그대로).
##   자르기 (굽기 작업 "live3d_horse_rider".cut): 사람 뼈 몫이 human_w 넘는 꼭짓점 + 구역(zones) 안 꼭짓점이 든 삼각형.
##   구역 outside면 말 몸통 폭(barrel: [높이, 반폭] 표)보다 바깥만 (기수 다리·치마), any면 몫과 상관없이 (등에 멘 통).
##   잘린 구멍은 새 기수 다리·엉덩이가 덮고, 말 재질은 양면으로 그려 남은 틈에 안쪽 털이 보이게 한다 (배경이 비치지 않게).
## 기수: Hips 쉬는 자세를 4군6진 기수 자리(seat)로 옮기고 scale배 (기수 묶음 그대로 — 원화 색·모양 그대로).
##   다리는 말 옆구리에 앉은 자세로 고정 (두 마디 IK: 엉덩이 관절 → 발목 ankle, 무릎은 앞으로) → fixed (horse_mount_clip.gd).
## 말 뼈(Horse_*)는 기수 뼈대에 뿌리 뼈로 더한다: 쉬는 자세 = X·T(관절), 묶음 = T(−관절) (horse_mount_rig.gd와 같은 식).
## 말 Hips 묶음 B = H′⁻¹·X (X = 메시 → 뼈대): 쉬는 자세에서 말 꼭짓점이 4군6진 모델 자리 그대로.

const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const LEG_BONES := ["UpLeg", "Leg", "Foot", "ToeBase"]


## rider: 기수 모델 인스턴스 (바뀜). horse: 4군6진 가공 모델 인스턴스 (읽기만). hc: 4군6진 "live3d_horse". rc: "live3d_horse_rider".
## 돌려줌 {"x": 메시 → 뼈대, "hips_rest": 새 Hips 쉬는 자세, "fixed": {뼈: 로컬 회전}, "cut": 자른 꼭짓점, "kept": 남긴 삼각형, "check": 말 메시 → 모델}
static func build(rider: Node, horse: Node, hc: Dictionary, rc: Dictionary) -> Dictionary:
	var rskel := rider.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rmi := rider.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var hmi := horse.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var hskel := hmi.get_node(hmi.skeleton) as Skeleton3D
	var x := model_xf(rider, rskel).affine_inverse()
	var out := {"x": x, "check": model_xf(horse, hskel) * Rig.mesh_to_skel(hskel, hmi.skin)}
	var hb := rskel.find_bone("Hips")
	var h0 := rskel.get_bone_rest(hb)
	var s := float(rc.get("scale", 1.0))
	var h1 := Transform3D(h0.basis.orthonormalized().scaled(Vector3.ONE * s), x * v3(rc["seat"]))
	rskel.set_bone_rest(hb, h1)
	rskel.set_bone_pose(hb, h1)
	out["hips_rest"] = h1
	var skin := Skin.new()
	skin.add_named_bind("Hips", h1.affine_inverse() * x)
	var idx := {"Hips": 0}
	for p: String in Pose.part_names(hc):
		var j := Pose.part_joint(hc, p)
		var b := rskel.add_bone(Rig.PREFIX + p)
		rskel.set_bone_rest(b, x * Transform3D(Basis.IDENTITY, j))
		rskel.set_bone_pose(b, x * Transform3D(Basis.IDENTITY, j))
		skin.add_named_bind(Rig.PREFIX + p, Transform3D(Basis.IDENTITY, -j))
		idx[Rig.PREFIX + p] = skin.get_bind_count() - 1
	var mi := MeshInstance3D.new()
	mi.name = "Horse"
	mi.mesh = _cut_mesh(hmi, hskel, idx, rc["cut"], out)
	mi.skin = skin
	rmi.get_parent().add_child(mi)
	mi.transform = rmi.transform
	mi.skeleton = rmi.skeleton
	out["fixed"] = _seat_legs(rskel, x, rc)
	return out


## 4군6진 메시에서 기수를 자른 말 몸. 묶음은 새 번호로 (Hips·Horse_*만, 사람 뼈 몫은 Hips로).
static func _cut_mesh(hmi: MeshInstance3D, hskel: Skeleton3D, idx: Dictionary, cut: Dictionary, out: Dictionary) -> ArrayMesh:
	var src := hmi.mesh as ArrayMesh
	var names: Array = []
	for i in hmi.skin.get_bind_count():
		var n := String(hmi.skin.get_bind_name(i))
		names.append(n if n != "" else hskel.get_bone_name(hmi.skin.get_bind_bone(i)))
	var arr := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var drop := PackedByteArray()
	drop.resize(verts.size())
	var nb := PackedInt32Array()
	nb.resize(bones.size())
	var nw := PackedFloat32Array()
	nw.resize(weights.size())
	var ncut := 0
	for i in verts.size():
		var sums := {}
		var human := 0.0
		for j in per:
			var w := weights[i * per + j]
			var name := String(names[bones[i * per + j]])
			if not idx.has(name):
				human += w
				name = "Hips"
			sums[name] = float(sums.get(name, 0.0)) + w
		if cut_vertex(verts[i], human, float(sums.get("Hips", 0.0)), cut):
			drop[i] = 1
			ncut += 1
		var k := 0
		for name: String in sums:
			if k < per:
				nb[i * per + k] = int(idx[name])
				nw[i * per + k] = float(sums[name])
				k += 1
	var tri: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var remap := PackedInt32Array()
	remap.resize(verts.size())
	remap.fill(-1)
	var keep := PackedInt32Array()
	var ntri := PackedInt32Array()
	for t in tri.size() / 3:
		var a := tri[t * 3]
		var b := tri[t * 3 + 1]
		var c := tri[t * 3 + 2]
		if drop[a] or drop[b] or drop[c]:
			continue
		for v in [a, b, c]:
			if remap[v] < 0:
				remap[v] = keep.size()
				keep.append(v)
			ntri.append(remap[v])
	arr[Mesh.ARRAY_BONES] = nb
	arr[Mesh.ARRAY_WEIGHTS] = nw
	for slot in arr.size():
		if slot != Mesh.ARRAY_INDEX and arr[slot] != null:
			arr[slot] = _pick(arr[slot], keep, verts.size())
	arr[Mesh.ARRAY_INDEX] = ntri
	out["cut"] = ncut
	out["kept"] = ntri.size() / 3
	var m := ArrayMesh.new()
	var fmt := src.surface_get_format(0)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 0)
	var mat := (src.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED  # 잘린 틈으로 안쪽 털 (배경이 비치지 않게)
	m.surface_set_material(0, mat)
	return m


## 자를 꼭짓점인가 (파이썬 미리보기 cut.py와 같은 규칙).
static func cut_vertex(p: Vector3, human_w: float, hips_w: float, cut: Dictionary) -> bool:
	if human_w > float(cut.get("human_w", 0.5)):
		return true
	for zone: Dictionary in cut["zones"]:
		var zr: Array = zone["z"]
		var yr: Array = zone["y"]
		if p.z < float(zr[0]) or p.z > float(zr[1]) or p.y < float(yr[0]) or p.y > float(yr[1]):
			continue
		if not zone.get("any", false) and hips_w < 0.5:
			continue
		if zone.get("outside", false) and absf(p.x - float(cut.get("cx", 0.0))) <= barrel(p.y, cut["barrel"]) + float(cut.get("margin", 0.0)):
			continue
		return true
	return false


## 말 몸통 반폭 (높이 표를 잇는 선, 바깥은 끝값).
static func barrel(y: float, table: Array) -> float:
	if y <= float(table[0][0]):
		return float(table[0][1])
	for i in range(1, table.size()):
		if y <= float(table[i][0]):
			var a: Array = table[i - 1]
			var b: Array = table[i]
			return lerpf(float(a[1]), float(b[1]), (y - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(table[-1][1])


## 앉은 다리: 엉덩이 관절 → 발목(ankle, 메시 좌표, 오른쪽은 x 반대) 두 마디 IK, 무릎 앞. 발·발끝은 쉬는 자세 그대로.
static func _seat_legs(skel: Skeleton3D, x: Transform3D, rc: Dictionary) -> Dictionary:
	var fixed := {}
	for side: String in ["Left", "Right"]:
		var sign := 1.0 if side == "Left" else -1.0
		var up := skel.find_bone(side + "UpLeg")
		var lg := skel.find_bone(side + "Leg")
		var ft := skel.find_bone(side + "Foot")
		var par := skel.get_bone_global_rest(skel.get_bone_parent(up))
		var g_up := skel.get_bone_global_rest(up)
		var hip := g_up.origin
		var knee0 := skel.get_bone_global_rest(lg).origin
		var ank0 := skel.get_bone_global_rest(ft).origin
		var an: Array = rc["ankle"]
		var tgt := x * Vector3(sign * float(an[0]), float(an[1]), float(an[2]))
		var two := Pose.ik2(hip, tgt, hip.distance_to(knee0), knee0.distance_to(ank0), 1.0)
		var b_up := Basis(Quaternion((knee0 - hip).normalized(), ((two[0] as Vector3) - hip).normalized())) * g_up.basis
		fixed[side + "UpLeg"] = (par.basis.inverse() * b_up).get_rotation_quaternion()
		var g_lg := Transform3D(b_up, hip) * skel.get_bone_rest(lg)
		var ank1 := g_lg * skel.get_bone_rest(ft).origin
		var b_lg := Basis(Quaternion((ank1 - g_lg.origin).normalized(), ((two[1] as Vector3) - (two[0] as Vector3)).normalized())) * g_lg.basis
		fixed[side + "Leg"] = (b_up.inverse() * b_lg).get_rotation_quaternion()
		for rest_bone in [side + "Foot", side + "ToeBase"]:
			var b := skel.find_bone(rest_bone)
			if b >= 0:
				fixed[rest_bone] = skel.get_bone_rest(b).basis.get_rotation_quaternion()
	return fixed


## 뼈대 노드 → 모델 뿌리 공간.
static func model_xf(root: Node, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## 꼭짓점마다 값 배열에서 keep 차례로 고른다 (한 꼭짓점 몫 = 배열 길이 / n).
static func _pick(src: Variant, keep: PackedInt32Array, n: int) -> Variant:
	var per: int = (src.size() / n) if n > 0 else 1
	var dst: Variant = src.duplicate()
	dst.resize(keep.size() * per)
	for i in keep.size():
		for j in per:
			dst[i * per + j] = src[keep[i] * per + j]
	return dst
