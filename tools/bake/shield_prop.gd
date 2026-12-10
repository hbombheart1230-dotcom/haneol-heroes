class_name ShieldProp
extends RefCounted
## 굽기 때 방패병의 방패: KayKit(CC0) 방패 메시를 나무 결로 칠해 몸 앞에 세운다. 뼈에 붙이면 손이 돌 때 같이 뒤집혀
## 방패로 안 읽히므로, 칸마다 가슴 자리를 따라가되 방향은 몸 앞쪽·똑바로 둔다.
## 작업의 "shield": {"scene": res://…glb, "node": 메시 이름, "height": 세계 m, "color": "#rrggbb", "forward": m, "bone": 가슴 뼈,
## "turn": 메시 앞면 보정(도), "hide_model": 방패만 찍기}. 동작의 "shield": "hold"(기본)·"push"·"break"·"down".


static func make(cfg: Dictionary) -> Node3D:
	if String(cfg.get("shape", "")) == "bow":
		return _bow(cfg)
	var src: Node = (load(String(cfg["scene"])) as PackedScene).instantiate()
	var found := src.find_child(String(cfg["node"]), true, false) as MeshInstance3D
	var root := Node3D.new()
	if found == null:
		push_error("ShieldProp: 메시 없음 %s" % cfg["node"])
		src.free()
		return root
	var mi := MeshInstance3D.new()
	mi.mesh = found.mesh
	mi.material_override = BoneProp._wood(Color(String(cfg.get("color", "#8c5f36"))))
	var box := found.mesh.get_aabb()
	var k := float(cfg.get("height", 0.95)) / maxf(box.size.y, 0.001)
	mi.scale = Vector3.ONE * k
	mi.rotation_degrees = Vector3(0, float(cfg.get("turn", 0.0)), 0)
	mi.position = -(Basis(Vector3.UP, deg_to_rad(float(cfg.get("turn", 0.0)))) * box.get_center()) * k  # 가운데를 root 원점에
	root.add_child(mi)
	src.free()
	return root


## 칸 하나의 자리: 가슴 자리 + 몸 앞쪽. t = 동작 진행 0~1.
static func place(shield: Node3D, skel: Skeleton3D, cfg: Dictionary, mode: String, t: float, face: float) -> void:
	var bone := skel.find_bone(String(cfg.get("bone", "Spine"))) if skel else -1
	var chest := Vector3(0, 1.0, 0)
	if bone >= 0:
		chest = skel.global_transform * skel.get_bone_global_pose(bone).origin
	var pose := offsets(mode, t, float(cfg.get("forward", 0.4)), chest.y)
	var turn := Basis(Vector3.UP, face)
	if mode == "hand" and skel:  # 활: 손에서 몸 쪽으로 조금 당기고(팔이 짧게 보여 떠 보이던 것), 옆에서도 휨이 보이게 비튼다
		var spine := skel.find_bone("Spine")
		if spine >= 0:
			var mid := skel.global_transform * skel.get_bone_global_pose(spine).origin
			var pull := float(cfg.get("pull", 0.0))
			chest = Vector3(lerpf(chest.x, mid.x, pull), chest.y, lerpf(chest.z, mid.z, pull))
		turn = Basis(Vector3.UP, face + deg_to_rad(float(cfg.get("turn", 0.0))))
	shield.global_transform = Transform3D(turn * Basis(Vector3.RIGHT, pose.z),
		Vector3(chest.x, pose.y, chest.z) + turn * Vector3(0, 0, pose.x))


## 활 (왜구 궁수): 위아래로 선 휜 나무 살 여섯 토막 + 시위. 손 자리에 똑바로 (동작 "shield": "hand"), 쓰러지면 눕는다.
static func _bow(cfg: Dictionary) -> Node3D:
	var root := Node3D.new()
	var h := float(cfg.get("height", 0.95))
	var bulge := float(cfg.get("curve", 0.2))
	var rad := float(cfg.get("radius", 0.022))
	var wood := BoneProp._wood(Color(String(cfg.get("color", "#6b4a2e"))))
	var pts: Array[Vector3] = []
	for i in 7:
		var y := lerpf(-0.5, 0.5, i / 6.0)
		pts.append(Vector3(0, y * h, bulge * (1.0 - 4.0 * y * y) - bulge * 0.3))
	for i in 6:
		_rod(root, pts[i], pts[i + 1], rad, wood)
	_rod(root, pts[0], pts[6], rad * 0.3, BoneProp._mat(Color(String(cfg.get("string_color", "#d8cdb0")))))
	return root


static func _rod(parent: Node3D, a: Vector3, b: Vector3, rad: float, mat: Material) -> void:
	var d := b - a
	BoneProp._cyl(parent, rad, d.length(), (a + b) * 0.5, mat)
	var m := parent.get_child(parent.get_child_count() - 1) as MeshInstance3D
	m.rotation = Vector3(atan2(d.z, d.y), 0, 0)  # 원통(+Y)을 y-z 평면의 방향으로


## (앞쪽 거리, 높이, 앞으로 눕는 각) — 순수 계산.
static func offsets(mode: String, t: float, forward: float, chest_y: float) -> Vector3:
	var high := chest_y - 0.12
	match mode:
		"hand":  # 손뼈 자리 그대로 (chest_y 자리에 손 높이가 온다)
			return Vector3(0.0, chest_y, 0.0)
		"push":  # 가운데 칸에서 앞으로 내지른다
			return Vector3(forward + 0.35 * sin(PI * clampf(t, 0.0, 1.0)), high, 0.0)
		"break":  # 앞으로 젖혀지며 떨어진다
			return Vector3(forward - 0.1 * t, lerpf(high, 0.3, t * t), lerpf(0.0, deg_to_rad(75.0), t))
		"down":  # 앞 바닥에 누움
			return Vector3(forward - 0.15, 0.12, deg_to_rad(90.0))
	return Vector3(forward, high, 0.0)
