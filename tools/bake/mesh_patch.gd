class_name MeshPatch
extends RefCounted
## 칼과 갑옷이 한 그물로 붙은 모델에서 칼을 떼면 갑옷에 구멍이 나고 칼 뒷면이 빈다 (이만주, 12-29). 이미 있는 세모를 복사해 메운다.
## 굽기 작업의 "mesh_patch": [{"boxes": [캡슐·상자…], "bone": 이 뼈에 가장 많이 묶인 꼭짓점만 (없으면 모두), "mirror": x, "inset": m}, …] (RigidWeapon 꼴, 메시 좌표 m)
##   mirror 있음 = 성한 쪽을 x 거울로 뒤집어 반대쪽에 (뼈도 Left ↔ Right). inset만큼 몸 안쪽에 두어 성한 자리에서는 가려진다.
##   mirror 없음 = 뒷면: 같은 자리에 거꾸로 감은 세모 (칼 뒤쪽, 밑창 없는 신발 속).
## 새 그림·재질·메시 노드를 만들지 않는다. 팔을 다시 묶고(ArmRebind) 칼을 묶은 뒤, 한 모델에 한 번만.

const RW := preload("res://tools/bake/rigid_weapon.gd")
const DONE := &"mesh_patched"


## 복사한 세모 수.
static func apply(model: Node, list: Array) -> int:
	if model.has_meta(DONE):
		return 0
	model.set_meta(DONE, true)
	var count := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if skel == null:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var more := PackedInt32Array()
		for c: Dictionary in list:
			more.append_array(_copy(a, idx, per, c, mi.skin, skel))
		count += more.size() / 3
		idx.append_array(more)
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = m
	return count


static func _copy(a: Array, idx: PackedInt32Array, per: int, c: Dictionary, skin: Skin, skel: Skeleton3D) -> PackedInt32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var total := v.size()  # 아래에서 v도 함께 길어진다
	var want := RW.bind_index(skin, skel, String(c.get("bone", "")))
	var ok := PackedByteArray()
	ok.resize(v.size())
	for i in v.size():
		var best := i * per
		for j in range(i * per, i * per + per):
			best = j if w[j] > w[best] else best
		ok[i] = 1 if (bones[best] == want or not c.has("bone")) and RW.inside(v[i], c["boxes"]) else 0
	var src := PackedInt32Array()
	var made := {}
	var more := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		if not (ok[idx[t]] and ok[idx[t + 1]] and ok[idx[t + 2]]):
			continue
		for q: int in [idx[t], idx[t + 2], idx[t + 1]]:  # 거꾸로 감는다 (거울이든 뒷면이든)
			if not made.has(q):
				made[q] = v.size() + src.size()
				src.append(q)
			more.append(made[q])
	var flip := c.has("mirror")
	var to := _swapped(skin, skel) if flip else {}
	var mid := float(c.get("mirror", 0.0))
	var inset := float(c.get("inset", 0.0))
	for ch in a.size():
		if a[ch] == null or ch == Mesh.ARRAY_INDEX:
			continue
		var arr: Variant = a[ch]
		var n: int = arr.size() / total
		for q in src:
			if ch == Mesh.ARRAY_VERTEX and flip:
				var x := 2.0 * mid - v[q].x
				arr.append(Vector3(x - signf(x - mid) * inset, v[q].y, v[q].z))
			elif ch == Mesh.ARRAY_NORMAL:
				var o: Vector3 = arr[q]
				arr.append(Vector3(-o.x, o.y, o.z) if flip else -o)
			elif ch == Mesh.ARRAY_BONES and flip:
				for j in per:
					arr.append(to[bones[q * per + j]])
			else:
				for j in n:
					arr.append(arr[q * n + j])
		a[ch] = arr
	return more


## 묶음 번호 → 반대쪽 뼈의 묶음 번호.
static func _swapped(skin: Skin, skel: Skeleton3D) -> Dictionary:
	var out := {}
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		var o := n.replace("Left", "Right") if n.contains("Left") else n.replace("Right", "Left")
		var k := RW.bind_index(skin, skel, o)
		out[i] = k if k >= 0 else i
	return out
