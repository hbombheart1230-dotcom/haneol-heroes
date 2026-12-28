extends SceneTree
## 자동 뼈대에 다리뼈가 아예 없는 모델에 다리를 단다 (12-29, 여진 숲 용사·객귀 성벽 궁수: 발이 아래팔뼈의 덤 뼈에 묶여
## 팔을 들면 다리가 몸길이만큼 끌려갔다). ArmRebind는 다리뼈가 이미 있어야 쓸 수 있어 따로 둔다.
## 굽기 작업의 "leg_rig": {"joints": {"Left": [엉덩관절, 무릎, 발목, 발끝], "Right": …}, "legs": [뼈…], "near": m, "to": {덤 뼈: 뼈}}
##   joints = 메시 좌표(m, 앞 = +Z). LeftUpLeg·LeftLeg·LeftFoot·LeftToeBase를 엉덩이뼈 밑에 만든다 (다른 모델의 동작을 그대로 받는 이름).
##   legs = 다리·치마를 나눠 묶을 원래 뼈: 그 뼈의 몫을 높이로 엉덩이 → 허벅지 → 정강이 → 발에 나눈다. 정강이 선에서 near보다 먼 것(치맛자락)은 허벅지에.
##   to = 엉뚱한 부모에 달린 덤 뼈(손가락·소매)의 몫을 옮길 뼈.
## 만든 뒤 동작을 다리뼈까지 다시 옮기고(retarget_res.gd), 그다음에 rigid_patch.gd (팔·무기).
##   godot --headless --path . -s res://tools/bake/leg_rig.gd -- fg_forest_brave [gu_yan_wall_archer ...]
## 원본에서 다시 가공할 때(pack_model이 이 도구를 부르지 않는다): pack_model → leg_rig → retarget_res(동작마다) → rigid_patch 순서. 빠뜨리면 다리뼈가 없다.
## 말 탄 여진 기마·몰이꾼(fg_rider·fg_driver)은 가공된 모델에 rigid_patch를 다시 돌리지 않는다: 작업의 "Hips" 항목이 말 다리를 엉덩이뼈로 되돌린다.

const RW := preload("res://tools/bake/rigid_weapon.gd")
const DONE := &"leg_rigged"
const CHAIN := ["UpLeg", "Leg", "Foot", "ToeBase"]
const MID := 0.07    # 두 다리 사이 치마: 가운데서 이만큼(m)에 걸쳐 두 허벅지가 나눠 든다
const HIP := 0.16    # 엉덩이 → 허벅지로 넘어가는 높이(m)
const KNEE := 0.05
const ANKLE := 0.035


func _initialize() -> void:
	for n in OS.get_cmdline_user_args():
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))
		var path := "res://assets/live3d/%s/model.scn" % n
		var model: Node = (load(path) as PackedScene).instantiate()
		var count := apply(model, job["leg_rig"])
		for node in model.find_children("*", "", true, false):
			node.owner = model
		var ps := PackedScene.new()
		ps.pack(model)
		print("LEGRIG %s verts=%d save=%d" % [n, count, ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)])
		model.free()
	quit()


## 다시 묶은 꼭짓점 수. 한 모델에 한 번만.
static func apply(model: Node, cfg: Dictionary) -> int:
	if model.has_meta(DONE):
		return 0
	model.set_meta(DONE, true)
	var count := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if skel == null:
			continue
		mi.skin = mi.skin.duplicate()
		var made := _bones(skel, mi.skin, cfg["joints"])
		var a := mi.mesh.surface_get_arrays(0)
		count += _bind(a, mi.skin, skel, made, cfg)
		var eight := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() == (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = m
	return count


## 다리뼈 여덟 개와 그 묶음. "Left" → [허벅지, 정강이, 발, 발끝] 묶음 번호.
static func _bones(skel: Skeleton3D, skin: Skin, joints: Dictionary) -> Dictionary:
	var hips := skel.find_bone("Hips")
	var hips_bind := skin.get_bind_pose(RW.bind_index(skin, skel, "Hips"))
	var out := {}
	for side: String in joints:
		var parent := hips
		var from := Vector3.ZERO
		var at := PackedInt32Array()
		for k in CHAIN.size():
			var spot := hips_bind * _v(joints[side][k])  # 엉덩이뼈 좌표
			var b := skel.add_bone(side + CHAIN[k])
			skel.set_bone_parent(b, parent)
			skel.set_bone_rest(b, Transform3D(Basis(), spot - from))
			skel.set_bone_pose(b, skel.get_bone_rest(b))
			skin.add_named_bind(side + CHAIN[k], Transform3D(Basis(), spot).affine_inverse() * hips_bind)
			at.append(skin.get_bind_count() - 1)
			parent = b
			from = spot
		out[side] = at
	return out


static func _bind(a: Array, skin: Skin, skel: Skeleton3D, made: Dictionary, cfg: Dictionary) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var hips := RW.bind_index(skin, skel, "Hips")
	var legs := {}
	for n: String in cfg["legs"]:
		legs[RW.bind_index(skin, skel, n)] = true
	var to := {}
	for n: String in cfg.get("to", {}):
		to[RW.bind_index(skin, skel, n)] = RW.bind_index(skin, skel, String(cfg["to"][n]))
	var count := 0
	for i in v.size():
		var sum := {}
		var low := 0.0
		for j in range(i * per, i * per + per):
			if legs.has(bones[j]):
				low += w[j]
			elif w[j] > 0.0:
				var b: int = to.get(bones[j], bones[j])
				sum[b] = float(sum.get(b, 0.0)) + w[j]
		if low > 0.0:
			count += 1
			var part := leg_weights(v[i], made, cfg["joints"], hips, float(cfg["near"]))
			for b: int in part:
				sum[b] = float(sum.get(b, 0.0)) + low * float(part[b])
		var order := sum.keys()
		order.sort_custom(func(x: int, y: int) -> bool: return sum[x] > sum[y])
		order.resize(mini(order.size(), per))
		var total := 0.0
		for b: int in order:
			total += sum[b]
		for j in per:
			bones[i * per + j] = order[j] if j < order.size() else 0
			w[i * per + j] = float(sum[order[j]]) / total if j < order.size() else 0.0
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = w
	return count


## 한 꼭짓점의 몫 (묶음 번호 → 무게, 합 1): 엉덩이에서 발까지 높이로, 정강이에서 먼 옷은 허벅지까지만.
static func leg_weights(p: Vector3, made: Dictionary, joints: Dictionary, hips: int, near: float) -> Dictionary:
	var out := {}
	var left := smoothstep(-MID, MID, p.x)
	for side: String in made:
		var share := left if side == "Left" else 1.0 - left
		if share <= 0.0:
			continue
		var hip := _v(joints[side][0])
		var knee := _v(joints[side][1])
		var foot := _v(joints[side][2])
		var toe := _v(joints[side][3])
		var down := 1.0 - smoothstep(hip.y - HIP, hip.y + 0.02, p.y)
		var axis := Geometry3D.get_closest_point_to_segment(p, knee, foot)
		var sole := Geometry3D.get_closest_point_to_segment(p, foot, toe)
		var own := 1.0 - smoothstep(near, near + 0.03, minf(p.distance_to(axis), p.distance_to(sole)))
		var shin := (1.0 - smoothstep(knee.y - KNEE, knee.y + KNEE, p.y)) * own
		var sole_part := 1.0 - smoothstep(foot.y - ANKLE, foot.y + ANKLE, p.y)
		var at: PackedInt32Array = made[side]
		out[hips] = float(out.get(hips, 0.0)) + share * (1.0 - down)
		for pair: Array in [[at[0], down * (1.0 - shin)], [at[1], down * shin * (1.0 - sole_part)], [at[2], down * shin * sole_part]]:
			if pair[1] > 0.0:
				out[pair[0]] = share * float(pair[1])
	return out


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
