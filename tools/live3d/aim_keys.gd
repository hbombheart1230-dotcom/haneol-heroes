class_name AimKeys
extends RefCounted
## 손에 든 긴 것(깃대·칼)이 동작 내내 볼 쪽을 시각마다 정한다 (12-29: 여진 정예병 깃대, 여진 기마 칼). 새기는 것은 LevelClip.
## 작업 동작의 "live_level"에 더하는 값:
##   "keys": [[초, 앞, 위, 오른쪽], …] — 사이는 둥글게 잇는다. [초]만 적으면 그때는 원래 동작이 겨눈 쪽 (이웃도 그러면 그 사이는 그대로).
##   "side": 메시 좌표의 옆쪽(깃발이 달린 쪽), "side_to": [앞, 위, 오른쪽] — 긴 축 둘레로 돌려 옆쪽을 이리로. 없으면 돌리지 않는다.


## 칸마다 볼 쪽 (모델이 +Z를 볼 때를 turn으로 돌린 좌표). own = 칸마다 원래 겨눈 쪽.
static func ways(own: Array[Vector3], step: float, length: float, keys: Array, turn: Basis) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in own.size():
		var t := minf(i * step, length)
		var a: Array = keys[0]
		var b: Array = keys[-1]
		for k: Array in keys:
			if float(k[0]) <= t:
				a = k
		for j in range(keys.size() - 1, -1, -1):
			if float(keys[j][0]) >= t:
				b = keys[j]
		if a.size() == 1 and b.size() == 1:
			out.append(own[i])
			continue
		var span := float(b[0]) - float(a[0])
		var w := smoothstep(0.0, 1.0, (t - float(a[0])) / span) if span > 0.0 else 0.0
		out.append(_way(a, own, step, turn).slerp(_way(b, own, step, turn), w))
	return out


static func _way(k: Array, own: Array[Vector3], step: float, turn: Basis) -> Vector3:
	if k.size() == 1:
		return own[clampi(roundi(float(k[0]) / step), 0, own.size() - 1)]
	return (turn * dir(k.slice(1))).normalized()


## [앞, 위, 오른쪽] → 모델 좌표 (오른손은 -X).
static func dir(v: Array) -> Vector3:
	return Vector3(-float(v[2]) if v.size() > 2 else 0.0, float(v[1]), float(v[0])).normalized()


## LevelWeapon이 긴 축을 way로 맞춘 뒤, 그 축 둘레로 돌려 옆쪽을 want로.
static func twist(model: Node, skel: Skeleton3D, cfg: Dictionary, way: Vector3, want: Vector3) -> void:
	var skin := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).skin
	var bone := skel.find_bone(String(cfg["bone"]))
	var world := skel.global_transform.basis
	var pose := world * skel.get_bone_global_pose(bone).basis
	var parent := world * skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis
	var s: Array = cfg["side"]
	var now := (pose * (skin.get_bind_pose(RigidWeapon.bind_index(skin, skel, cfg["bone"])).basis * Vector3(s[0], s[1], s[2]))).slide(way)
	var to := want.slide(way)
	if now.length() < 0.0001 or to.length() < 0.0001:
		return
	var turned := Basis(way, now.signed_angle_to(to, way)) * pose.orthonormalized()
	skel.set_bone_pose_rotation(bone, (parent.orthonormalized().inverse() * turned).get_rotation_quaternion())
