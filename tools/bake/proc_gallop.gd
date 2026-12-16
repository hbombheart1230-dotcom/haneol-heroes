class_name ProcGallop
extends RefCounted
## 다리가 굳은 말 모델(사람 뼈대에 말을 통째로 묶은 Meshy 기마병, fg_rider)에 굽기용 질주 다리를 단다 (말발굽 미끄러짐 12-14).
## 크레딧 없이: 다리 상자 안 꼭짓점을 새 뼈 네 개(뿌리 = 엉덩이·어깨 피벗)에 묶고, 굽는 칸마다 그 뼈를 앞뒤로 돌린다.
## 작업의 "gallop": {"bone": "Hips", "anims": ["run"], "stance": 0.4, "lift": 0.08,
##   "legs": [{"name", "box": [x0,y0,z0,x1,y1,z1], "blend": [y_lo, y_hi], "pivot": [x,y,z], "swing", "phase", "bias"}]}
## 좌표는 메시 좌표(m, 앞 = +Z, rigid와 같은 좌표). y_lo 아래는 다리 뼈 100%, y_hi까지 몸통과 섞어 이음매가 찢어지지 않게.
## 한 바퀴: 디딤(stance 몫) 동안 -swing → +swing 고르게(발이 땅을 뒤로 민다), 나머지는 들어 올려 앞으로 (lift m).


## 모델에 다리 뼈를 더하고 꼭짓점을 묶는다. 만든 뼈 번호 목록 (cfg 다리 순서).
static func setup(model: Node, cfg: Dictionary) -> Array:
	var made: Array = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var src := mi.mesh as ArrayMesh
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if src == null or mi.skin == null or skel == null:
			continue
		var skin := mi.skin.duplicate() as Skin
		var hb := RigidWeapon.bind_index(skin, skel, String(cfg.get("bone", "Hips")))
		var hips := skel.find_bone(String(cfg.get("bone", "Hips")))
		if hb < 0 or hips < 0:
			continue
		var hips_bind := skin.get_bind_pose(hb)
		var binds: Array = []
		for leg: Dictionary in cfg["legs"]:
			var p: Array = leg["pivot"]
			var rest := Transform3D(Basis(), hips_bind * Vector3(p[0], p[1], p[2]))
			var b := skel.find_bone("Gallop" + String(leg["name"]))
			if b < 0:
				b = skel.add_bone("Gallop" + String(leg["name"]))
				skel.set_bone_parent(b, hips)
				skel.set_bone_rest(b, rest)
			skel.set_bone_pose(b, rest)
			skin.add_named_bind(skel.get_bone_name(b), rest.affine_inverse() * hips_bind)
			binds.append(skin.get_bind_count() - 1)
			made.append(b)
		var out := ArrayMesh.new()
		var n := 0
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for i in verts.size():
				for k in binds.size():
					var w := leg_weight(verts[i], cfg["legs"][k])
					if w <= 0.0:
						continue
					n += 1
					for j in per:
						bones[i * per + j] = binds[k] if j == 0 else (hb if j == 1 else 0)
						weights[i * per + j] = w if j == 0 else (1.0 - w if j == 1 else 0.0)
					break
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			var eight := bones.size() == verts.size() * 8
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {},
				Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			out.surface_set_material(s, src.surface_get_material(s))
		mi.mesh = out
		mi.skin = skin
		print("gallop leg verts: ", n)
		cfg["_axis"] = (hips_bind.basis * Vector3.RIGHT).normalized()
		cfg["_up"] = hips_bind.basis * Vector3.UP  # 메시 1 m를 뼈 좌표로 (축척 포함)
	return made


## 상자 안이면 높이로 섞은 다리 몫 (0 = 몸통 그대로).
static func leg_weight(p: Vector3, leg: Dictionary) -> float:
	if not RigidWeapon.inside(p, [leg["box"]]):
		return 0.0
	var bl: Array = leg["blend"]
	return clampf((float(bl[1]) - p.y) / maxf(float(bl[1]) - float(bl[0]), 0.001), 0.0, 1.0)


## 한 바퀴의 k(0~1)에서 다리 각도(라디안)와 들림(m).
static func leg_at(leg: Dictionary, k: float, stance: float, lift: float) -> Vector2:
	var a := float(leg.get("swing", 24.0))
	var s := fposmod(k + float(leg.get("phase", 0.0)), 1.0)
	var deg := 0.0
	var up := 0.0
	if s < stance:
		deg = -a + 2.0 * a * s / stance
	else:
		var u := (s - stance) / (1.0 - stance)
		deg = a - 2.0 * a * (0.5 - 0.5 * cos(PI * u))
		up = lift * sin(PI * u)
	return Vector2(deg_to_rad(deg + float(leg.get("bias", 0.0))), up)


## 굽는 칸 f/frames의 다리 자세 (질주 동작이 아니면 쉬는 자세).
static func pose(skel: Skeleton3D, cfg: Dictionary, bones: Array, key: String, f: int, frames: int) -> void:
	if skel == null or bones.is_empty():
		return
	var on := (cfg.get("anims", ["run"]) as Array).has(key)
	var k := float(f) / maxf(float(frames), 1.0)
	for i in bones.size():
		var b: int = bones[i]
		var rest := skel.get_bone_rest(b)
		var la := leg_at(cfg["legs"][i], k, float(cfg.get("stance", 0.4)), float(cfg.get("lift", 0.08))) if on else Vector2.ZERO
		skel.set_bone_pose_position(b, rest.origin + (cfg.get("_up", Vector3.UP) as Vector3) * la.y)
		skel.set_bone_pose_rotation(b, Quaternion(cfg.get("_axis", Vector3.RIGHT) as Vector3, la.x))
		skel.set_bone_pose_scale(b, Vector3.ONE)
