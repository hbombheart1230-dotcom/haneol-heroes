class_name SkinTighten
extends RefCounted
## 긴 도포·망토·칼집이 팔다리 뼈에 묶여 동작 때 판자처럼 늘어나는 것 막기 (굽기 전에 모델에 적용).
## 팔·다리(손가락 포함) 뼈에 묶인 꼭짓점이 그 뼈 마디에서 정한 거리보다 멀면, 그 몫을 가장 가까운 몸통 마디로 옮긴다.
## 굽기 설정: "tighten": {"arm": 0.16, "leg": 0.2}  (m, 메시 좌표)
## "to_legs": m — 자동 뼈대가 다리 살을 손에 묶은 몸(2026-12-04, 걷기가 미끄러져 보임): 다리 마디에서 m 안이면 몸통 대신 다리로.

const ARMS := ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
const LEGS := ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
const TORSO := ["Hips", "Spine02", "Spine01", "Spine"]
## 마디의 끝 뼈 (손·발은 끝 뼈가 없으면 점으로 본다).
const NEXT := {"Hips": "Spine02", "Spine02": "Spine01", "Spine01": "Spine", "Spine": "neck",
	"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase",
	"RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase"}


## 모델의 모든 스킨 메시에 적용. 옮긴 꼭짓점 수.
static func apply(model: Node, cfg: Dictionary) -> int:
	var total := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var src := mi.mesh as ArrayMesh
		if src == null or mi.skin == null:
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			total += _move(verts, bones, weights, _binds(mi.skin, skel), cfg)
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			var eight := bones.size() == verts.size() * 8
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {},
				Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			out.surface_set_material(s, src.surface_get_material(s))
		mi.mesh = out
	return total


## 묶음마다 {limit: 허용 거리(몸통 묶음은 0), a, b: 마디 두 끝, torso: 몸통인지}. 해당 없으면 빈 값.
static func _binds(skin: Skin, skel: Skeleton3D) -> Array:
	var at := {}  # 뼈 이름 → 기본 자세 자리
	for b in skel.get_bone_count():
		at[skel.get_bone_name(b)] = skel.get_bone_global_rest(b).origin
	var out: Array = []
	for i in skin.get_bind_count():
		var name := String(skin.get_bind_name(i))
		var bone := skel.find_bone(name) if name != "" else skin.get_bind_bone(i)
		# 손가락처럼 목록에 없는 뼈는 위로 올라가 팔다리·몸통 뼈를 찾는다
		while bone >= 0:
			name = skel.get_bone_name(bone)
			if name in ARMS or name in LEGS or name in TORSO:
				break
			bone = skel.get_bone_parent(bone)
		if bone < 0:
			out.append({})
			continue
		var a: Vector3 = at[name]
		var end: String = NEXT.get(name, "")
		out.append({"name": name, "a": a, "b": at.get(end, a), "torso": name in TORSO,
			"arm": name in ARMS})
	return out


static func _dist(p: Vector3, seg: Dictionary) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, seg["a"], seg["b"]))


static func _move(verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array,
		binds: Array, cfg: Dictionary) -> int:
	var per := bones.size() / maxi(verts.size(), 1)
	var torso: Array = []  # [묶음 번호, 마디]
	for i in binds.size():
		var seg: Dictionary = binds[i]
		if not seg.is_empty() and ((seg["torso"] and seg["name"] in TORSO) or (float(cfg.get("to_legs", 0.0)) > 0.0 and seg["name"] in LEGS)):
			torso.append([i, seg])
	if torso.is_empty():
		return 0
	var n := 0
	for v in verts.size():
		var moved := false
		for j in per:
			var k := v * per + j
			var seg: Dictionary = binds[bones[k]] if bones[k] < binds.size() else {}
			if weights[k] <= 0.0 or seg.is_empty() or seg["torso"]:
				continue
			var limit := float(cfg.get("arm" if seg["arm"] else "leg", 0.0))
			if limit <= 0.0 or _dist(verts[v], seg) <= limit:
				continue
			var best: int = torso[0][0]
			var near := INF
			for t: Array in torso:
				var d := _dist(verts[v], t[1])
				if t[1]["name"] in LEGS and d > float(cfg.get("to_legs", 0.0)):  # 다리 가까이(그 거리 안)만 다리로
					continue
				if d < near:
					near = d
					best = t[0]
			bones[k] = best
			moved = true
		if moved:
			n += 1
	return n
