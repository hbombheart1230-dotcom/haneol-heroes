class_name FlagCloth
extends RefCounted
## 깃대에 달린 천만 흔들리게 한다 (12-29 여진 정예병: 깃대까지 몸 뼈에 나뉘어 휘던 것). 깃대는 "rigid"로 손뼈 하나에 묶고,
## 천은 손뼈 밑에 뼈 하나를 더해 깃대에서 멀수록 그 뼈를 따르게 한다. 흔들림은 동작 파일에 미리 새긴다 — 게임은 아무것도 더 하지 않는다.
## 굽기 작업의 "flag": {"bone": 새 뼈 이름, "on": 깃대를 쥔 뼈, "at": 천이 달린 자리, "pole": [아래, 위] 깃대 축, "hang": 천이 늘어진 쪽,
##   "side": 깃대에서 천 쪽, "boxes": 천을 고르는 상자, "near"·"far": 깃대에서 이 거리(m)까지 손만·이 거리부터 천 뼈만} (메시 좌표 m)
## 순서: RigidWeapon(깃대·천 모두 손뼈에) → apply → LevelClip(손목) → bake. 몇 번 해도 같다.

const STEP := 1.0 / 30.0
const PULL := 11.0  # 천이 늘어질 쪽으로 돌아가는 빠르기 (rad/s)
const DAMP := 0.45  # 흔들림이 잦아드는 정도 (1 = 흔들리지 않음)
const DRAG := 0.22  # 움직인 만큼 뒤로 날림 (m/s마다)
const WIND := 0.22
const WIND_SEC := 0.8
const WIDEST := 1.1  # 쥔 자세에서 가장 크게 돌아가는 각 (rad)


## 천 뼈를 더하고 천을 묶는다. 묶은 꼭짓점 수 (뼈가 이미 있으면 그 뼈를 다시 맞춘다).
static func apply(model: Node, cfg: Dictionary) -> int:
	var count := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if skel == null:
			continue
		mi.skin = mi.skin.duplicate()
		var hand := RigidWeapon.bind_index(mi.skin, skel, cfg["on"])
		var hold := mi.skin.get_bind_pose(hand)
		var spot := Transform3D(Basis(), hold * _v(cfg["at"]))
		var b := skel.find_bone(cfg["bone"])
		if b < 0:
			b = skel.add_bone(cfg["bone"])
		skel.set_bone_parent(b, skel.find_bone(cfg["on"]))
		skel.set_bone_rest(b, spot)
		skel.set_bone_pose(b, spot)
		var tie := RigidWeapon.bind_index(mi.skin, skel, cfg["bone"])
		if tie < 0:
			tie = mi.skin.get_bind_count()
			mi.skin.add_named_bind(cfg["bone"], spot.affine_inverse() * hold)
		else:
			mi.skin.set_bind_pose(tie, spot.affine_inverse() * hold)
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		for i in v.size():
			var k := share(v[i], cfg)
			if k <= 0.0 or bones[i * per] != hand or w[i * per] < 0.99:
				continue
			count += 1
			w[i * per] = 1.0 - k
			bones[i * per + 1] = tie
			w[i * per + 1] = k
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = w
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = m
	return count


## 순수: 이 자리가 천 뼈를 따르는 몫 (깃대·상자 밖 0 → 천 끝 1).
static func share(p: Vector3, cfg: Dictionary) -> float:
	if not RigidWeapon.inside(p, cfg["boxes"]):
		return 0.0
	var q := Geometry3D.get_closest_point_to_segment(p, _v(cfg["pole"][0]), _v(cfg["pole"][1]))
	return smoothstep(float(cfg["near"]), float(cfg["far"]), p.distance_to(q))


## 흔들림을 동작에 새긴다. 새긴 키 수. loop면 끝과 처음이 이어지게 세 바퀴째를 쓴다.
static func bake(host: Node, model: Node3D, clip: Animation, cfg: Dictionary, loop: bool) -> int:
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var skin := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).skin
	var path := NodePath("%s:%s" % [model.get_path_to(skel), cfg["bone"]])
	var t := clip.find_track(path, Animation.TYPE_ROTATION_3D)
	if t >= 0:
		clip.remove_track(t)
	host.add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"c", clip)
	ap.add_animation_library(&"", lib)
	ap.play(&"c")
	var hand := skel.find_bone(cfg["on"])
	var hold := skin.get_bind_pose(RigidWeapon.bind_index(skin, skel, cfg["on"]))
	var n := ceili(clip.length / STEP)
	var held: Array[Transform3D] = []  # 칸마다 메시 → 쥔 자세
	for k in n + 1:
		ap.seek(minf(k * STEP, clip.length), true)
		held.append(skel.global_transform * skel.get_bone_global_pose(hand) * hold)
	model.remove_child(ap)
	ap.free()
	host.remove_child(model)
	var way := sway(held, cfg, loop)
	t = clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(t, path)
	for k in n + 1:
		var from := (held[k].basis * _v(cfg["hang"])).normalized()
		var turn := Quaternion(from, way[k])
		var grip := (held[k].basis * hold.basis.inverse()).orthonormalized()  # 손뼈의 지금 돌림
		clip.rotation_track_insert_key(t, minf(k * STEP, clip.length), (grip.inverse() * Basis(turn) * grip).get_rotation_quaternion())
	return n + 1


## 순수: 칸마다 천이 늘어진 쪽 (길이 1). 아래와 깃대 바깥쪽 사이로 용수철처럼 돌아가고, 움직이면 뒤로 날린다.
static func sway(held: Array[Transform3D], cfg: Dictionary, loop: bool) -> Array[Vector3]:
	var last := held.size() - 1
	var beats := maxi(1, roundi(last * STEP / WIND_SEC))
	var rest: Array[Vector3] = []
	for k in held.size():
		var was := held[(k - 1 + last) % last if loop else maxi(k - 1, 0)] * _v(cfg["at"])
		var go := (held[k] * _v(cfg["at"]) - was) / STEP
		if loop and k in [0, last]:
			go = Vector3.ZERO if last < 2 else (held[1] * _v(cfg["at"]) - held[0] * _v(cfg["at"])) / STEP
		var side := (held[k].basis * _v(cfg["side"])).normalized()
		var wind := WIND * sin(TAU * beats * k / last) * side.cross(Vector3.UP).normalized() + WIND * 0.6 * sin(TAU * beats * k / last + 1.3) * side
		rest.append((Vector3.DOWN + side * 0.7 + wind - (go * DRAG).limit_length(1.2)).normalized())
	var at := rest[0]
	var speed := Vector3.ZERO
	var out: Array[Vector3] = []
	for round_no in 3 if loop else 1:
		out.clear()
		for k in held.size():
			if k > 0:
				for sub in 4:
					speed += ((rest[k] - at) * PULL * PULL - speed * 2.0 * DAMP * PULL) * STEP * 0.25
					at = (at + speed * STEP * 0.25).normalized()
			var from := (held[k].basis * _v(cfg["hang"])).normalized()
			var wide := from.angle_to(at)
			out.append(from.slerp(at, WIDEST / wide) if wide > WIDEST else at)
	if loop:
		out[last] = out[0]
	return out


## 작업의 동작 파일마다 새긴다 (여러 적이 함께 쓰는 파일 = 이 모델 폴더 밖의 것은 건드리지 않는다). 고친 파일 수.
static func patch(host: Node, model_path: String, d: Live3DHeroData, cfg: Dictionary) -> int:
	var done := {}
	for c in d.clips:
		var file := String(c.get("file", ""))
		if done.has(file) or not file.begins_with(model_path.get_base_dir() + "/"):
			continue
		var model := (load(model_path) as PackedScene).instantiate() as Node3D
		var clip := load(file) as Animation
		print("FLAG %s keys=%d" % [file, bake(host, model, clip, cfg, bool(c.get("loop", false)))])
		done[file] = ResourceSaver.save(clip, file, ResourceSaver.FLAG_COMPRESS)
		model.free()
	return done.size()


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
