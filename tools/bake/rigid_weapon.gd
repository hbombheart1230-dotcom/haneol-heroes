class_name RigidWeapon
extends RefCounted
## 손에 든 무기를 손뼈에만 묶는다 (굽기 전에 모델에 적용).
## Meshy 자동 뼈대는 무기를 몸의 일부로 보고 가까운 뼈(다리·팔뚝)에 나눠 묶어서, 긴 창·붓이 걸을 때 구겨진다.
## 굽기 설정의 "rigid": {"bone": "RightHand", "boxes": [[x0, y0, z0, x1, y1, z1], ...]} —
## 기본 자세(rest)에서 상자 안에 있는 꼭짓점을 그 뼈 하나에 100% 묶는다. 상자는 메시 좌표(m).
## "cut": {"boxes": [...], "point": [x, y, z]} — 손에 묶은 뒤 그 상자 안 정점을 한 점으로 모은다 (모델이 칼끝을 바닥에 꺾어 눕혀 만든 경우).
## 숫자 7개 [x0, y0, z0, x1, y1, z1, r]는 캡슐(두 점을 잇는 선에서 r 안): 비스듬한 창 자루만 골라 묶는다
## (상자는 자루 옆의 소매·발까지 잡아 손에 붙여 버렸다 — 왜군 병사 창이 꺾이고 떨어지던 원인, 2026-11-23).
## "tear": true — 손에 묶은 것과 몸(손·아래팔이 아닌 뼈)을 잇는 세모를 뺀다. 손에 든 것과 옷이 한 그물로 붙은 모델에서
## 치마가 등불에 끌려 늘어나던 것 (등불 무사, 12-29).
## "grow": g — 안쪽에서 삼각형으로 이어진 꼭짓점을 g만큼 부풀린 모양 안에서 더 묶는다 (넓은 칼날이 반만 묶여 찢어지지 않게).


## 상자 안이면 true.
static func inside(p: Vector3, boxes: Array) -> bool:
	for b in boxes:
		if b.size() >= 7:
			if in_capsule(p, Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), float(b[6])):
				return true
		elif p.x >= float(b[0]) and p.y >= float(b[1]) and p.z >= float(b[2]) \
				and p.x <= float(b[3]) and p.y <= float(b[4]) and p.z <= float(b[5]):
			return true
	return false


## 선분 a–b에서 거리 r 안인지.
static func in_capsule(p: Vector3, a: Vector3, b: Vector3, r: float) -> bool:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t) <= r


## 스킨에서 이 뼈를 가리키는 묶음 번호 (없으면 -1).
static func bind_index(skin: Skin, skel: Skeleton3D, bone: String) -> int:
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		if n == "" and skel:
			n = skel.get_bone_name(skin.get_bind_bone(i))
		if n == bone:
			return i
	return -1


## 상자·캡슐을 g만큼 부풀린 사본.
static func inflate(boxes: Array, g: float) -> Array:
	var out := []
	for b in boxes:
		if b.size() >= 7:
			out.append([b[0], b[1], b[2], b[3], b[4], b[5], float(b[6]) + g])
		else:
			out.append([float(b[0]) - g, float(b[1]) - g, float(b[2]) - g, float(b[3]) + g, float(b[4]) + g, float(b[5]) + g])
	return out


## 묶을 꼭짓점 표시. grow > 0이면 안쪽 꼭짓점에서 삼각형으로 이어진 꼭짓점을 grow만큼 부풀린 모양 안에서 넓혀 간다
## (같은 자리 꼭짓점 = UV 솔기도 함께): 넓은 칼날·굽은 칼이 캡슐 밖으로 삐져나와 반만 손에 묶여 찢어지던 것 (12-16).
static func select(verts: PackedVector3Array, indices: PackedInt32Array, boxes: Array, grow: float) -> PackedByteArray:
	var sel := PackedByteArray()
	sel.resize(verts.size())
	for i in verts.size():
		sel[i] = 1 if inside(verts[i], boxes) else 0
	if grow <= 0.0 or indices.is_empty():
		return sel
	var outer := inflate(boxes, grow)
	var ok := PackedByteArray()
	ok.resize(verts.size())
	var same := {}  # 자리 → 꼭짓점들
	for i in verts.size():
		ok[i] = 1 if inside(verts[i], outer) else 0
		if ok[i]:
			var k := verts[i].snappedf(0.0001)
			if not same.has(k):
				same[k] = PackedInt32Array()
			same[k].append(i)
	var near := {}  # 부푼 모양 안 꼭짓점 → 이웃 (모양 안 삼각형만)
	for t in range(0, indices.size() - 2, 3):
		var tri := [indices[t], indices[t + 1], indices[t + 2]]
		for v: int in tri:
			if ok[v]:
				if not near.has(v):
					near[v] = PackedInt32Array()
				for w: int in tri:
					if w != v and ok[w]:
						near[v].append(w)
	var queue := PackedInt32Array()
	for i in verts.size():
		if sel[i] and ok[i]:
			queue.append(i)
	var head := 0
	while head < queue.size():
		var v := queue[head]
		head += 1
		var nb: PackedInt32Array = near.get(v, PackedInt32Array())
		for w in nb:
			if sel[w]:
				continue
			for u: int in same[verts[w].snappedf(0.0001)]:
				if not sel[u]:
					sel[u] = 1
					queue.append(u)
	# 같은 자리 꼭짓점 (솔기): 처음 안쪽 것도 짝을 맞춘다
	for k in same:
		var g: PackedInt32Array = same[k]
		var any := false
		for u in g:
			any = any or sel[u] == 1
		if any:
			for u in g:
				sel[u] = 1
	return sel


## 한 표면의 뼈·가중치 배열을 고친다. 고친 꼭짓점 수를 돌려준다.
static func rebind(verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array,
		boxes: Array, bind: int, indices := PackedInt32Array(), grow := 0.0) -> int:
	if verts.is_empty() or bind < 0:
		return 0
	var per := bones.size() / verts.size()
	var sel := select(verts, indices, boxes, grow)
	var n := 0
	for i in verts.size():
		if not sel[i]:
			continue
		n += 1
		for j in per:
			bones[i * per + j] = bind if j == 0 else 0
			weights[i * per + j] = 1.0 if j == 0 else 0.0
	return n


## 상자 안 꼭짓점을 한 점으로 모아 그 부분을 안 보이게 한다 (손에 든 창 지우기). 모은 꼭짓점 수.
static func hide_verts(verts: PackedVector3Array, boxes: Array, point: Vector3) -> int:
	var n := 0
	for i in verts.size():
		if inside(verts[i], boxes):
			verts[i] = point
			n += 1
	return n


## 묶은 꼭짓점과 몸 꼭짓점을 함께 가진 세모를 뺀 목록. hand[뼈 묶음 번호] = 1이면 손·아래팔 (이어진 채로 둔다).
static func tear(indices: PackedInt32Array, sel: PackedByteArray, bones: PackedInt32Array, weights: PackedFloat32Array,
		hand: PackedByteArray) -> PackedInt32Array:
	var per := bones.size() / sel.size()
	var out := PackedInt32Array()
	for t in range(0, indices.size() - 2, 3):
		var held := false
		var body := false
		for k in 3:
			var v := indices[t + k]
			if sel[v]:
				held = true
				continue
			var top := v * per
			for j in range(v * per, v * per + per):
				if weights[j] > weights[top]:
					top = j
			body = body or hand[bones[top]] == 0
		if not (held and body):
			out.append_array([indices[t], indices[t + 1], indices[t + 2]])
	return out


## 스킨 묶음마다 손·손가락·아래팔 뼈인가 (tear).
static func hand_binds(skin: Skin, skel: Skeleton3D) -> PackedByteArray:
	var out := PackedByteArray()
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		if n == "" and skel:
			n = skel.get_bone_name(skin.get_bind_bone(i))
		out.append(1 if n.contains("Hand") or n.contains("ForeArm") else 0)
	return out


## 모델의 모든 스킨 메시에 적용. 고친 꼭짓점 수.
static func apply(model: Node, cfg: Dictionary) -> int:
	var boxes: Array = cfg.get("boxes", [])
	var bone := String(cfg.get("bone", "RightHand"))
	var total := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var src := mi.mesh as ArrayMesh
		if src == null or mi.skin == null:
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var bind := bind_index(mi.skin, skel, String(cfg.get("hide_bone", bone)) if cfg.get("hide", false) else bone)
		if bind < 0:
			continue
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if cfg.get("hide", false):  # 무기를 묶는 대신 지운다
				var hp: Array = cfg.get("hide_point", [0, 1.0, 0])
				var hv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				rebind(hv, bones, weights, boxes, bind)  # 지운 부분이 손에 끌려 늘어나지 않게 다른 뼈(몸통)에 묶는다
				total += hide_verts(hv, boxes, Vector3(hp[0], hp[1], hp[2]))
				arr[Mesh.ARRAY_VERTEX] = hv
			else:
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var grow := float(cfg.get("grow", 0.0))
				total += rebind(arr[Mesh.ARRAY_VERTEX], bones, weights, boxes, bind, idx, grow)
				if cfg.get("tear", false):
					arr[Mesh.ARRAY_INDEX] = tear(idx, select(arr[Mesh.ARRAY_VERTEX], idx, boxes, grow), bones, weights, hand_binds(mi.skin, skel))
				if cfg.has("cut"):  # 바닥에 꺾여 누운 칼끝을 한 점으로 모아 끝을 뾰족하게 (이만주, 2026-12-13)
					var cv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var cp: Array = cfg["cut"].get("point", [0, 0, 0])
					var cb: Array = cfg["cut"].get("boxes", [])
					rebind(cv, bones, weights, cb, bind)  # 모은 점도 손에 (발끝 뼈에 남으면 끝이 늘어난다)
					total += hide_verts(cv, cb, Vector3(cp[0], cp[1], cp[2]))
					arr[Mesh.ARRAY_VERTEX] = cv
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			var eight := bones.size() == (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {},
				Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			out.surface_set_material(s, src.surface_get_material(s))
		mi.mesh = out
	return total
