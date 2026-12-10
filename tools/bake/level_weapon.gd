class_name LevelWeapon
extends RefCounted
## 손에 든 총·활처럼 겨누는 것의 끝을 몸 앞쪽 수평으로 맞춘다 (굽기 때 칸마다, 동작 자세를 잡은 뒤).
## 옮겨 쓴 사격 동작은 원본과 손 모양이 달라 총구가 바닥을 본다.
## 동작 설정의 "level": {"bone": "RightHand", "from": [x, y, z], "to": [x, y, z]} — 기본 자세(rest)의 손잡이·총구 자리,
## 메시 좌표(m, rigid와 같은 좌표). 그 뼈 하나만 돌린다.


## dir(지금 겨눈 쪽)을 want로 돌린 뒤의 뼈 자리 회전 (부모 뼈 기준). 모두 같은 좌표계의 값.
static func local_rotation(parent: Basis, bone: Basis, dir: Vector3, want: Vector3) -> Quaternion:
	var turn := Basis(Quaternion(dir.normalized(), want.normalized()))
	return (parent.orthonormalized().inverse() * (turn * bone.orthonormalized())).get_rotation_quaternion()


## 모델의 지금 자세에서 cfg의 뼈를 돌려 겨눈 쪽을 forward(세계 좌표)로. 돌렸으면 true.
static func apply(model: Node, skel: Skeleton3D, cfg: Dictionary, forward: Vector3) -> bool:
	var name := String(cfg.get("bone", "RightHand"))
	var bone := skel.find_bone(name) if skel else -1
	if bone < 0:
		return false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var skin := (node as MeshInstance3D).skin
		if skin == null:
			continue
		var bind := RigidWeapon.bind_index(skin, skel, name)
		if bind < 0:
			continue
		var a: Array = cfg["from"]
		var b: Array = cfg["to"]
		var mesh_dir := Vector3(b[0], b[1], b[2]) - Vector3(a[0], a[1], a[2])
		var world := skel.global_transform.basis
		var pose := world * skel.get_bone_global_pose(bone).basis
		var parent := skel.get_bone_parent(bone)
		var parent_pose := world * skel.get_bone_global_pose(parent).basis if parent >= 0 else world
		var dir := pose * (skin.get_bind_pose(bind).basis * mesh_dir)  # 메시 → 뼈 → 지금 자세
		skel.set_bone_pose_rotation(bone, local_rotation(parent_pose, pose, dir, forward))
		return true
	return false
