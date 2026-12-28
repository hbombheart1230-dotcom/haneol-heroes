class_name BladeTwin
extends RefCounted
## 한 손의 칼을 그대로 복사해 다른 손에도 쥐인다 (명량 쌍칼 검객 12-29: 이름은 쌍칼인데 왼손이 빈 자루).
## 굽기 작업의 "blade_twin": {"bone": "LeftHand", "blade": [캡슐…], "grow": g, "src": {"at", "dir", "side"}, "dst": {"at", "dir", "side"}, "drop": [캡슐…]}
##   blade = 복사할 칼(자루·날밑·날), drop = 뺄 것(빈 자루, 허리에 찬 칼). 캡슐은 RigidWeapon 꼴, 메시 좌표(m).
##   at = 주먹에서 자루가 나오는 자리, dir = 거기서 칼끝 쪽, side = 칼날이 기우는 쪽을 정할 방향(아래팔이 뻗은 쪽). src의 틀을 dst의 틀에 맞춘다.
## 새 그림·재질·메시 노드를 만들지 않는다 (같은 텍스처 자리를 쓰니 그리기 횟수 그대로). 팔을 다시 묶은(ArmRebind) 뒤에 한다.

const RW := preload("res://tools/bake/rigid_weapon.gd")
const DONE := &"blade_twinned"  # 두 번 하면 칼이 셋이 된다 → 한 모델에 한 번만


## 복사한 세모·뺀 세모 수.
static func apply(model: Node, cfg: Dictionary) -> Dictionary:
	var out := {"copied": 0, "dropped": 0}
	if model.has_meta(DONE):
		return out
	model.set_meta(DONE, true)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		var hand := RW.bind_index(mi.skin, skel, String(cfg["bone"])) if skel else -1
		if hand < 0:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
		var grow := float(cfg.get("grow", 0.0))
		var blade := RW.select(v, idx, cfg["blade"], grow)
		var drop := RW.select(v, idx, cfg.get("drop", []), grow)
		var from := frame(cfg["src"])
		var move := frame(cfg["dst"]) * from.affine_inverse()
		var keep := PackedInt32Array()
		var more := PackedInt32Array()
		var made := {}
		var src := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var tri := [idx[t], idx[t + 1], idx[t + 2]]
			if drop[tri[0]] and drop[tri[1]] and drop[tri[2]]:
				out["dropped"] += 1
			else:
				keep.append_array(tri)
			if blade[tri[0]] and blade[tri[1]] and blade[tri[2]]:
				out["copied"] += 1
				for q: int in tri:
					if not made.has(q):
						made[q] = v.size() + src.size()
						src.append(q)
					more.append(made[q])
		keep.append_array(more)
		_add(a, src, move, hand, per)
		a[Mesh.ARRAY_INDEX] = keep
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = m
	return out


## {"at", "dir", "side"} → 자루 자리의 틀 (z = 칼끝 쪽, x = side에서 z를 뺀 쪽).
static func frame(c: Dictionary) -> Transform3D:
	var z := _v(c["dir"]).normalized()
	var s := _v(c["side"])
	var x := (s - z * s.dot(z)).normalized()
	return Transform3D(Basis(x, z.cross(x), z), _v(c["at"]))


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func _add(a: Array, src: PackedInt32Array, move: Transform3D, hand: int, per: int) -> void:
	for ch in a.size():
		if a[ch] == null or ch == Mesh.ARRAY_INDEX:
			continue
		var arr: Variant = a[ch]
		for q in src:
			match ch:
				Mesh.ARRAY_VERTEX:
					arr.append(move * (arr[q] as Vector3))
				Mesh.ARRAY_NORMAL:
					arr.append(move.basis * (arr[q] as Vector3))
				Mesh.ARRAY_TANGENT:
					var t := move.basis * Vector3(arr[q * 4], arr[q * 4 + 1], arr[q * 4 + 2])
					arr.append_array([t.x, t.y, t.z, arr[q * 4 + 3]])
				Mesh.ARRAY_BONES:
					for j in per:
						arr.append(hand if j == 0 else 0)
				Mesh.ARRAY_WEIGHTS:
					for j in per:
						arr.append(1.0 if j == 0 else 0.0)
				_:
					arr.append(arr[q])
		a[ch] = arr
