class_name ArmRebind
extends RefCounted
## 보이는 팔이 허리뼈에, 허리 천이 손뼈에 뒤바뀌어 묶인 모델을 고친다 (명량 쌍칼 검객, 12-29: 팔을 들면 갑옷이 부채꼴로 늘어남).
## 굽기 작업의 "arm_rebind": {"body": "Hips", "crumb": n, "flap": m, "arms": [{"side": "Right", "fore": [캡슐…], "hand": [캡슐…],
##   "sleeve": [캡슐…], "grow": g, "soft": m, "elbow": [x, y, z], "from": [x, y, z]}, …]} — 캡슐은 RigidWeapon 꼴, 메시 좌표(m).
## 1) fore·hand 안 = 진짜 팔(든 것까지): 아래팔·손뼈로. 팔꿈치에서 soft까지는 위팔과 나눠 묶는다.
## 2) 그 밖인데 이 팔뼈(딸린 뼈까지)에 묶인 것 = 옷: 몸뼈로 (sleeve 안이면 위팔뼈로). 팔마다 "body"를 적으면 그 뼈로 (좌우 치마 갑옷이 허벅지 뼈를 따르는 모델).
##    loose = ["Bone_031", …]: 보이는 위팔이 머리뼈에 매달린 덤 뼈에 묶인 모델(시마즈)은 그 뼈 이름을 적으면 위팔뼈로 옮긴다.
## 3) 팔과 몸을 잇는 세모는 빼고, 몸 쪽·팔 쪽에 저마다 묶인 복사 세모로 구멍을 메운다. 손 쪽 복사가 flap보다 넓으면(치마 자락) 버리고,
##    그러고 남은 crumb개 미만 세모의 조각도 버린다.
## 4) 보이는 아래팔(elbow에서 from 쪽)이 뼈와 다른 쪽을 보면 묶는 자세를 돌려 맞춘다.
##    뼈가 보이는 팔보다 훨씬 길면(철갑병 오른팔 두 배) "len": [위팔 m, 아래팔 m]로 뼈 길이도 줄인다 (동작은 돌림만 있어 그대로).
## 5) 다리도 같은 식 (철갑병 왼 정강이 뒤쪽이 허리뼈에 묶임): "bones": ["LeftUpLeg", "LeftLeg", "LeftFoot"], fore = 정강이, hand = 발.
##    옷 대신 허벅지뼈로 가고, 발은 toe(보이는 발목 → 발볼 쪽)를 발목뼈 → 발끝뼈 쪽에 맞춘다.
## 6) "keep": true = 팔은 이미 제 뼈에 잘 묶인 모델 (이만주): 캡슐 안에서 이 팔뼈에만 묶인 꼭짓점은 무게를 그대로 두어 팔꿈치가 부드럽다.
## 7) "head": {"at": [x, y, z], "pitch": 도} — 목뼈가 뒤로 누운 채 심긴 모델은 동작을 옮기면 머리가 그만큼 앞으로 꺾인다
##    (명량 창병: 투구가 가슴에 묻힘). 머리(딸린 덤 뼈까지)를 보이는 목 at 둘레로 pitch만큼 뒤로 세운다.
## 두 번 하면 두 번 돌아가므로, 한 모델에는 표시(meta)를 남겨 한 번만 한다.

const DONE := &"arm_rebound"
const RW := preload("res://tools/bake/rigid_weapon.gd")


static func apply(model: Node, cfg: Dictionary) -> Dictionary:
	var out := {"arm": 0, "cloth": 0, "torn": 0}
	if model.has_meta(DONE):
		return out
	model.set_meta(DONE, true)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if skel == null:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var per := bones.size() / v.size()
		var part := PackedByteArray()  # 0 몸, 1·2 = 팔
		part.resize(v.size())
		var side_no := 0
		mi.skin = mi.skin.duplicate()
		for arm: Dictionary in cfg["arms"]:
			side_no += 1
			var side := String(arm["side"])
			var names: Array = arm.get("bones", [side + "Arm", side + "ForeArm", side + "Hand"])
			var leg := arm.has("bones")
			var body := RW.bind_index(mi.skin, skel, String(arm.get("body", cfg.get("body", "Hips"))))
			var fore := RW.bind_index(mi.skin, skel, names[1])
			var hand := RW.bind_index(mi.skin, skel, names[2])
			var grow := float(arm.get("grow", 0.0))
			var upper := RW.bind_index(mi.skin, skel, names[0])
			var sleeve: Array = arm.get("sleeve", [])
			var in_fore := RW.select(v, idx, arm["fore"], grow)
			var in_hand := RW.select(v, idx, arm["hand"], grow)
			var mine := {}  # 이 팔의 아래팔 아래 묶음들
			for i in mi.skin.get_bind_count():
				var b := skel.find_bone(String(mi.skin.get_bind_name(i)))
				while b >= 0 and skel.get_bone_name(b) != names[1]:
					b = skel.get_bone_parent(b)
				if b >= 0:
					mine[i] = true
			var loose := {}  # 머리에 매달린 덤 뼈로 묶인 위팔·소매 → 위팔뼈
			for n: String in arm.get("loose", []):
				loose[RW.bind_index(mi.skin, skel, n)] = true
			var e: Array = arm["elbow"]
			var f: Array = arm["from"]
			var c := Vector3(e[0], e[1], e[2])  # 보이는 팔꿈치
			var axis := Vector3(f[0], f[1], f[2]).normalized()  # 보이는 아래팔이 뻗은 쪽
			var soft := float(arm.get("soft", 0.0))
			for i in v.size():
				if arm.get("keep", false) and (in_hand[i] or in_fore[i] or RW.inside(v[i], sleeve)) and _held(bones, w, i * per, per, mine, upper):
					part[i] = side_no if _held(bones, w, i * per, per, mine, -1, 0.5) else 0
					out["arm"] += mini(part[i], 1)
				elif in_hand[i] or in_fore[i]:
					part[i] = side_no
					out["arm"] += 1
					for j in per:
						bones[i * per + j] = (hand if in_hand[i] else fore) if j == 0 else 0
						w[i * per + j] = 1.0 if j == 0 else 0.0
					if soft > 0.0 and not in_hand[i]:  # 팔꿈치 둘레는 위팔과 나눠 묶어 이음매가 안 벌어지게
						var part_up := 1.0 - smoothstep(0.0, soft, (v[i] - c).dot(axis))
						bones[i * per + 1] = upper
						w[i * per] = 1.0 - part_up
						w[i * per + 1] = part_up
						if part_up > 0.5:
							part[i] = 0  # 위팔 쪽 소매는 원래 이음매 그대로 어깨에 이어 둔다
				elif part[i] == 0:
					var in_sleeve := RW.inside(v[i], sleeve)
					var n := 0.0
					for j in range(i * per, i * per + per):
						if loose.has(bones[j]):
							n += w[j]
							bones[j] = upper
						elif w[j] > 0.0 and (mine.has(bones[j]) or (in_sleeve and bones[j] == body)):
							n += w[j]
							bones[j] = upper if in_sleeve or leg else body
					if n > 0.3:
						out["cloth"] += 1
			# 묶는 자세를 돌려 보이는 아래팔을 뼈가 뻗은 쪽에, 보이는 팔꿈치를 팔꿈치 뼈에 맞춘다
			var toe_from := mi.skin.get_bind_pose(hand).affine_inverse().origin  # 줄이기 전의 발목뼈
			if arm.has("len"):
				_shorten(skel, mi.skin, [upper, fore, hand], arm["len"])
			var at := mi.skin.get_bind_pose(fore).affine_inverse().origin
			var to := (mi.skin.get_bind_pose(hand).affine_inverse().origin - at).normalized()
			var turn := Basis(Quaternion(axis, to))
			if leg:
				var foot := mi.skin.get_bind_pose(hand).affine_inverse().origin
				var ankle := c + axis * (foot - at).length()
				var o: Array = arm["toe"]
				var toe := RW.bind_index(mi.skin, skel, side + "ToeBase")
				var spin := Basis(Quaternion(Vector3(o[0], o[1], o[2]).normalized(), (mi.skin.get_bind_pose(toe).affine_inverse().origin - toe_from).normalized()))
				mi.skin.set_bind_pose(hand, mi.skin.get_bind_pose(hand) * Transform3D(spin, foot - spin * ankle))
			for b in [fore] if leg else [fore, hand]:
				mi.skin.set_bind_pose(b, mi.skin.get_bind_pose(b) * Transform3D(turn, at - turn * c))
		if cfg.has("head"):
			_lift_head(skel, mi.skin, cfg["head"])
		# 잇는 세모: 빼고, 갈래마다 복사 세모
		var keep := PackedInt32Array()
		var extra := []  # [원래 꼭짓점, 갈래의 뼈 배열을 빌릴 꼭짓점]
		var made := {}
		var more := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var tri := [idx[t], idx[t + 1], idx[t + 2]]
			var parts := {}
			for q: int in tri:
				if not parts.has(part[q]):
					parts[part[q]] = q
			if parts.size() == 1 or not _far(tri, part, bones, w, per, mi.skin, cfg["arms"]):
				keep.append_array(tri)
				continue
			out["torn"] += 1
			var wide := maxf(v[tri[0]].distance_to(v[tri[1]]), maxf(v[tri[1]].distance_to(v[tri[2]]), v[tri[2]].distance_to(v[tri[0]])))
			var flap := wide > float(cfg.get("flap", INF))
			for g: int in parts:
				if g > 0 and flap and String(mi.skin.get_bind_name(bones[int(parts[g]) * per])).ends_with("Hand"):
					continue  # 넓은 옷자락이 손·칼자루에 붙어 나부끼지 않게
				for q: int in tri:
					if part[q] == g:
						more.append(q)
						continue
					var k := "%d:%d" % [q, g]
					if not made.has(k):
						made[k] = v.size() + extra.size()
						extra.append([q, parts[g], g])
					more.append(made[k])
		keep.append_array(more)
		keep = _crumbs(keep, v, extra, int(cfg.get("crumb", 0)), out)
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = w
		_add(a, extra, per)
		a[Mesh.ARRAY_INDEX] = keep
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = m
	return out


## 머리뼈와 그 아래 덤 뼈의 묶는 자세를 목 둘레로 돌린다 (+ = 얼굴이 위로).
static func _lift_head(skel: Skeleton3D, skin: Skin, head: Dictionary) -> void:
	var o: Array = head["at"]
	var at := Vector3(o[0], o[1], o[2])
	var turn := Basis(Vector3.RIGHT, -deg_to_rad(float(head["pitch"])))
	for i in skin.get_bind_count():
		var b := skel.find_bone(String(skin.get_bind_name(i)))
		while b >= 0 and skel.get_bone_name(b) != "Head":
			b = skel.get_bone_parent(b)
		if b >= 0:
			skin.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(turn, at - turn * at))


## 아래팔·손뼈를 어깨 쪽으로 당겨 뼈 길이를 보이는 팔에 맞춘다. at = [위팔, 아래팔, 손] 묶음, 길이는 메시 자리(m).
static func _shorten(skel: Skeleton3D, skin: Skin, at: Array, want: Array) -> void:
	var was: Array[Transform3D] = []
	for b: int in at:
		was.append(skin.get_bind_pose(b).affine_inverse())
	var move := Vector3.ZERO
	for k in 2:
		var bone := was[k + 1].origin - was[k].origin
		var ratio := float(want[k]) / bone.length()
		move += bone * (ratio - 1.0)
		skin.set_bind_pose(at[k + 1], Transform3D(was[k + 1].basis, was[k + 1].origin + move).affine_inverse())
		var i := skel.find_bone(String(skin.get_bind_name(at[k + 1])))
		var rest := skel.get_bone_rest(i)
		rest.origin *= ratio
		skel.set_bone_rest(i, rest)
		skel.set_bone_pose_position(i, rest.origin)


## 이 꼭짓점의 무게가 이 팔(아래팔 아래 묶음들, up >= 0이면 위팔도)에 least 넘게 있나.
static func _held(bones: PackedInt32Array, w: PackedFloat32Array, at: int, per: int, mine: Dictionary, up: int, least := 0.95) -> bool:
	var sum := 0.0
	for j in range(at, at + per):
		sum += w[j] if mine.has(bones[j]) or bones[j] == up else 0.0
	return sum > least


## 위팔에 이어진 세모(팔꿈치)는 남긴다: 몸 쪽 꼭짓점이 모두 위팔·어깨 뼈(다리는 허벅지 뼈)면 false.
static func _far(tri: Array, part: PackedByteArray, bones: PackedInt32Array, w: PackedFloat32Array, per: int, skin: Skin, arms: Array) -> bool:
	var leg := false
	for q: int in tri:
		leg = leg or (part[q] > 0 and (arms[part[q] - 1] as Dictionary).has("bones"))
	for q: int in tri:
		if part[q] != 0:
			continue
		var best := q * per
		for j in range(q * per, q * per + per):
			if w[j] > w[best]:
				best = j
		var n := String(skin.get_bind_name(bones[best]))
		if not (n.ends_with("UpLeg") if leg else n.ends_with("LeftArm") or n.ends_with("RightArm") or n.ends_with("Shoulder")):
			return true
	return false


## 빼고 메운 자리에 남은 부스러기(이어진 세모가 crumb개보다 적은 조각)를 버린다. 처음부터 떨어져 있던 조각은 그대로.
static func _crumbs(idx: PackedInt32Array, v: PackedVector3Array, extra: Array, crumb: int, out: Dictionary) -> PackedInt32Array:
	if crumb <= 0:
		return idx
	var up := PackedInt32Array()
	for i in v.size() + extra.size():
		up.append(i)
	var find := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	var spot := {}  # 같은 자리·같은 갈래(솔기)는 한 점
	for i in up.size():
		var src: int = i if i < v.size() else extra[i - v.size()][0]
		var k := "%s:%d" % [v[src].snappedf(0.0001), 0 if i < v.size() else 1 + int(extra[i - v.size()][2])]
		if spot.has(k):
			up[find.call(i)] = find.call(spot[k])
		else:
			spot[k] = i
	for t in range(0, idx.size() - 2, 3):
		up[find.call(idx[t])] = find.call(idx[t + 1])
		up[find.call(idx[t + 1])] = find.call(idx[t + 2])
	var size := {}
	var cut := {}
	for t in range(0, idx.size() - 2, 3):
		var r: int = find.call(idx[t])
		size[r] = int(size.get(r, 0)) + 1
		if maxi(idx[t], maxi(idx[t + 1], idx[t + 2])) >= v.size():
			cut[r] = true
	var keep := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var r: int = find.call(idx[t])
		if cut.has(r) and size[r] < crumb:
			out["crumb"] = int(out.get("crumb", 0)) + 1
		else:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	return keep


## 복사 꼭짓점을 붙인다: 자리·색은 원래 것, 뼈는 갈래의 것.
static func _add(a: Array, extra: Array, per: int) -> void:
	for ch in a.size():
		if a[ch] == null or ch == Mesh.ARRAY_INDEX:
			continue
		var arr: Variant = a[ch]
		var step := 4 if ch == Mesh.ARRAY_TANGENT else per if ch == Mesh.ARRAY_BONES or ch == Mesh.ARRAY_WEIGHTS else 1
		for e: Array in extra:
			var src: int = e[1] if ch == Mesh.ARRAY_BONES or ch == Mesh.ARRAY_WEIGHTS else e[0]
			for j in step:
				arr.append(arr[src * step + j])
		a[ch] = arr
