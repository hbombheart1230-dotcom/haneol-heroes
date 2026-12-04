class_name ShieldProp
extends RefCounted
## 굽기 때 방패병의 방패: KayKit(CC0) 방패 메시를 나무 결로 칠해 몸 앞에 세운다. 뼈에 붙이면 손이 돌 때 같이 뒤집혀
## 방패로 안 읽히므로, 칸마다 가슴 자리를 따라가되 방향은 몸 앞쪽·똑바로 둔다.
## 작업의 "shield": {"scene": res://…glb, "node": 메시 이름, "height": 세계 m, "color": "#rrggbb", "forward": m, "bone": 가슴 뼈,
## "turn": 메시 앞면 보정(도), "hide_model": 방패만 찍기}. 동작의 "shield": "hold"(기본)·"push"·"break"·"down".


static func make(cfg: Dictionary) -> Node3D:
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
	shield.global_transform = Transform3D(turn * Basis(Vector3.RIGHT, pose.z),
		Vector3(chest.x, pose.y, chest.z) + turn * Vector3(0, 0, pose.x))


## (앞쪽 거리, 높이, 앞으로 눕는 각) — 순수 계산.
static func offsets(mode: String, t: float, forward: float, chest_y: float) -> Vector3:
	var high := chest_y - 0.12
	match mode:
		"push":  # 가운데 칸에서 앞으로 내지른다
			return Vector3(forward + 0.35 * sin(PI * clampf(t, 0.0, 1.0)), high, 0.0)
		"break":  # 앞으로 젖혀지며 떨어진다
			return Vector3(forward - 0.1 * t, lerpf(high, 0.3, t * t), lerpf(0.0, deg_to_rad(75.0), t))
		"down":  # 앞 바닥에 누움
			return Vector3(forward - 0.15, 0.12, deg_to_rad(90.0))
	return Vector3(forward, high, 0.0)
