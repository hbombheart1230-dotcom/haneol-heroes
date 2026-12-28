extends SceneTree
## 팔이 엉뚱한 뼈에 묶였나 전수로 잰다 (12-29, 명량 쌍칼 검객: 보이는 주먹이 허리뼈에 100% 묶여 팔을 들면 갑옷이 부채꼴로 늘어남).
## 모델은 읽기만 한다. 적마다 한 줄 JSON을 찍는다.
##   godot --headless --path . -s res://tools/live3d/arm_bind_check.gd -- [적 id ...]   (없으면 data/live3d 모두)
## l·r = 왼·오른 아래팔·주먹 자리 꼭짓점의 무게 가운데 허리·다리뼈 몫(%). 자리 = 기본 자세에서 팔꿈치→손목→손끝 선이 가장 가까운 뼈 선인 꼭짓점
## (선에서 키의 REACH 안). 늘어진 소매·치마가 팔에 붙어 있으면 그것도 센다.
## stretch = 공격 자세들에서 한 변이 기본 자세보다 가장 길어진 길이(m), arm = 그 가운데 팔뼈와 허리·다리뼈를 잇는 세모만.

const REACH := 0.07
const WIDE := 0.13  # 넓게 (lw·rw): 손뼈가 보이는 주먹에서 어긋난 모델도 주먹을 잡는다. 대신 손 옆 치마도 섞인다
const HAND := 0.14  # 손목에서 손끝까지 (키에 대한 몫)
const LONG := 0.15  # 이만큼(m) 넘게 늘어난 세모를 센다

enum {BODY, LEFT, RIGHT, LEG, OTHER}  # BODY = 허리, LEG = 다리, OTHER = 등·머리·위팔


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame  # 나무가 돌기 전에는 AnimationPlayer가 자세를 안 바꾼다
	var ids := Array(OS.get_cmdline_user_args())
	if ids.is_empty():
		for f in DirAccess.get_files_at("res://data/live3d"):
			ids.append(f.get_basename())
	for id: String in ids:
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		if d and ResourceLoader.exists(d.model_path):
			print("ARM ", JSON.stringify(_check(id, d)))
	quit()


## 뼈 이름 → 갈래. 이름 없는 덧뼈(Bone_034)는 이름 있는 부모를 따른다.
static func kind(skel: Skeleton3D, bone: int) -> int:
	while bone >= 0:
		var n := skel.get_bone_name(bone)
		if n.contains("ForeArm") or n.contains("Hand"):
			return LEFT if n.contains("Left") else RIGHT
		if n.contains("UpLeg") or n.contains("Leg") or n.contains("Foot") or n.contains("Toe"):
			return LEG
		if n.contains("Hips"):
			return BODY
		if n.contains("Spine") or n.contains("Arm") or n.contains("Shoulder") or n.contains("Head") or n.to_lower().contains("neck"):
			return OTHER
		bone = skel.get_bone_parent(bone)
	return OTHER


static func seg(p: Vector3, a: Vector3, b: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))


func _check(id: String, d: Live3DHeroData) -> Dictionary:
	var model: Node = (load(d.model_path) as PackedScene).instantiate()
	root.add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	ap.add_animation_library("", lib)
	var poses := []  # [동작, 시각]
	for c in d.clips:
		var file := String(c.get("file", ""))
		if not String(c["key"]).contains("attack") or not ResourceLoader.exists(file):
			continue
		var an := load(file) as Animation
		if an == null:
			continue
		var n := StringName(file.get_file().get_basename())
		if not lib.has_animation(n):
			lib.add_animation(n, an)
		var t: Array = c.get("times", [])
		if t.is_empty():
			var a := float(c.get("start", 0.0))
			var b := float(c.get("end", an.length))
			for k in 6:
				t.append(lerpf(a, b, k / 5.0))
		for x: float in t:
			if not poses.has([n, x]):
				poses.append([n, x])
	var out := {"id": id, "model": d.model_path, "l": 0.0, "r": 0.0, "lw": 0.0, "rw": 0.0, "ln": 0, "rn": 0, "stretch": 0.0, "arm": 0.0, "long": 0, "poses": poses.size()}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if skel and skel.find_bone("LeftHand") >= 0 and mi.mesh:
			_mesh(mi, skel, ap, poses, out)
	model.free()
	return out


func _mesh(mi: MeshInstance3D, skel: Skeleton3D, ap: AnimationPlayer, poses: Array, out: Dictionary) -> void:
	var binds := mi.skin.get_bind_count()
	var bone_of := PackedInt32Array()
	var kinds := PackedInt32Array()
	for i in binds:
		var n := String(mi.skin.get_bind_name(i))
		bone_of.append(skel.find_bone(n) if n != "" else mi.skin.get_bind_bone(i))
		kinds.append(kind(skel, bone_of[i]))
	var at := {}
	for n in ["Hips", "neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
		var b := skel.find_bone(n)
		var k := bone_of.find(b)
		at[n] = mi.skin.get_bind_pose(k).affine_inverse().origin if b >= 0 and k >= 0 else Vector3.INF
	if not (at["LeftHand"] as Vector3).is_finite():
		return  # 말처럼 팔이 없는 메시
	var tall := mi.mesh.get_aabb().size.y * 0.74  # 발목~머리뼈 (발뼈 이름이 없는 모델도 있어 키로 잰다)
	# 메시 좌표 → 뼈대 → 화면 배율 (cm로 만든 뼈대도 m로). 기본 자세 = 묶을 때 자세 (뼈대의 rest가 다른 자세인 모델이 있다).
	var hip := maxi(bone_of.find(skel.find_bone("Hips")), 0)
	var grow := (skel.get_bone_global_pose(bone_of[hip]) * mi.skin.get_bind_pose(hip)).basis.get_scale().x
	var unit := skel.global_basis.get_scale().x * grow
	out["tall"] = snappedf(mi.mesh.get_aabb().size.y * unit, 0.01)
	var arms := [["LeftForeArm", "LeftHand"], ["RightForeArm", "RightHand"]]
	var tips := []
	for a in arms:
		tips.append(at[a[1]] + ((at[a[1]] - at[a[0]]) as Vector3).normalized() * tall * HAND)
	var body := [["Hips", "Head"], ["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"],
		["LeftArm", "LeftForeArm"], ["RightArm", "RightForeArm"], ["LeftUpLeg", "RightUpLeg"]]
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		var top := PackedInt32Array()  # 꼭짓점마다 가장 무거운 갈래
		var sum := [0.0, 0.0]
		var cnt := [0, 0]
		var wide := [0.0, 0.0]
		var many := [0, 0]
		for i in v.size():
			var share := [0.0, 0.0, 0.0, 0.0, 0.0]
			for j in range(i * per, i * per + per):
				share[kinds[bones[j]]] += w[j]
			top.append(share.find(share.max()))
			for h in 2:
				var near := minf(seg(v[i], at[arms[h][0]], at[arms[h][1]]), seg(v[i], at[arms[h][1]], tips[h]))
				if near > tall * WIDE:
					continue
				var other := 99.0
				for b in body:
					if not (at[b[0]] as Vector3).is_finite() or not (at[b[1]] as Vector3).is_finite():
						continue
					other = minf(other, seg(v[i], at[b[0]], at[b[1]]))
				if near >= other:
					continue
				many[h] += 1
				wide[h] += share[BODY] + share[LEG]
				if near <= tall * REACH:
					cnt[h] += 1
					sum[h] += share[BODY] + share[LEG]
		out["ln"] += cnt[0]
		out["rn"] += cnt[1]
		for h in 2:
			var k: String = ["lw", "rw"][h]
			out[k] = maxf(out[k], snappedf(100.0 * wide[h] / maxf(many[h], 1.0), 0.1))
		out["l"] = maxf(out["l"], snappedf(100.0 * sum[0] / maxf(cnt[0], 1.0), 0.1))
		out["r"] = maxf(out["r"], snappedf(100.0 * sum[1] / maxf(cnt[1], 1.0), 0.1))
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var long := {}
		for p in poses:
			ap.play(p[0])
			ap.seek(p[1], true)
			var now := _skin(v, bones, w, per, bone_of, skel, mi.skin, 1.0 / grow)
			for t in range(0, idx.size() - 2, 3):
				for k in 3:
					var a := idx[t + k]
					var b := idx[t + (k + 1) % 3]
					var more := (now[a].distance_to(now[b]) - v[a].distance_to(v[b])) * unit
					if more < 0.05:
						continue
					if more > LONG:
						long[t] = true
					if more > out["stretch"]:
						out["stretch"] = snappedf(more, 0.001)
						out["pose"] = p
						out["pair"] = [skel.get_bone_name(bone_of[_top(bones, w, per, a)]), skel.get_bone_name(bone_of[_top(bones, w, per, b)])]
					var x := mini(top[a], top[b])
					var y := maxi(top[a], top[b])
					if more > out["arm"] and ((x == BODY and (y == LEFT or y == RIGHT)) or (y == LEG and (x == LEFT or x == RIGHT))):
						out["arm"] = snappedf(more, 0.001)
						out["arm_pose"] = p
		out["long"] += long.size()


static func _top(bones: PackedInt32Array, w: PackedFloat32Array, per: int, i: int) -> int:
	var best := i * per
	for j in range(i * per, i * per + per):
		if w[j] > w[best]:
			best = j
	return bones[best]


## 뼈 자세대로 옮긴 꼭짓점 (메시 배율로).
static func _skin(v: PackedVector3Array, bones: PackedInt32Array, w: PackedFloat32Array, per: int, bone_of: PackedInt32Array,
		skel: Skeleton3D, skin: Skin, scale: float) -> PackedVector3Array:
	var m: Array[Transform3D] = []
	for i in bone_of.size():
		m.append((skel.get_bone_global_pose(bone_of[i]) * skin.get_bind_pose(i)).scaled(Vector3.ONE * scale))
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO
		for j in range(i * per, i * per + per):
			if w[j] > 0.0:
				p += (m[bones[j]] * v[i]) * w[j]
		out[i] = p
	return out
