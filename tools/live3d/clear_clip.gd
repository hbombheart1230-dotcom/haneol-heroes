class_name ClearClip
extends RefCounted
## 손에 묶은 긴 총이 맞고 쓰러지는 동작에서 제 몸·바닥을 뚫지 않게 손목만 돌린다 (12-29 총병 중장 둘).
## 원래 동작은 빈손이라 총신이 얼굴·몸통 속으로 들어간다. 칸마다 원래 쪽에 가장 가까우면서 몸 밖인 쪽을 고르고, 앞뒤 칸과 부드럽게 잇는다.
## 작업 동작의 "live_clear": {"bone", "from": 개머리, "to": 총구} (메시 좌표 m, LevelWeapon 꼴). 새기는 것은 LevelClip.

const DIRS := 260  # 고를 수 있는 쪽의 수 (공 위에 고르게)
const POINTS := 9  # 총을 따라 재는 점
const FLOOR := 0.03
const KEEP := 0.35  # 원래 쪽에서 벗어나는 값
const TURN := 6.0  # 앞 칸과 달라지는 값 (제곱)
const DEEP := 60.0  # 몸속으로 들어간 깊이(m)의 값
## 몸통 [뼈, 뼈, 반지름 m]. 총을 쥔 팔의 아래팔·손은 닿는 것이 맞아 뺀다.
const BODY := [["Hips", "Spine", 0.16], ["Spine", "neck", 0.15], ["Head", "head_end", 0.13],
	["LeftUpLeg", "LeftLeg", 0.09], ["RightUpLeg", "RightLeg", 0.09], ["LeftLeg", "LeftFoot", 0.06], ["RightLeg", "RightFoot", 0.06],
	["LeftArm", "LeftForeArm", 0.05], ["RightArm", "RightForeArm", 0.05], ["RightForeArm", "RightHand", 0.05]]


## 지금 자세의 몸 [[점, 점, 반지름], …] (세계 좌표).
static func body(skel: Skeleton3D) -> Array:
	var out := []
	for b: Array in BODY:
		var i := skel.find_bone(b[0])
		var j := skel.find_bone(b[1])
		if i >= 0 and j >= 0:
			out.append([skel.global_transform * skel.get_bone_global_pose(i).origin, skel.global_transform * skel.get_bone_global_pose(j).origin, b[2]])
	return out


## 지금 자세에서 총의 [쥔 자리, 쪽(길이 1), 개머리까지, 총구까지].
static func gun(model: Node, skel: Skeleton3D, cfg: Dictionary) -> Array:
	var skin := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).skin
	var pose := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(cfg["bone"]))
	var at := pose * skin.get_bind_pose(RigidWeapon.bind_index(skin, skel, cfg["bone"]))
	var a := at * _v(cfg["from"])
	var b := at * _v(cfg["to"])
	var dir := (b - a).normalized()
	var grip := (pose.origin - a).dot(dir)
	return [a + dir * grip, dir, -grip, a.distance_to(b) - grip]


static func _v(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


## 총이 몸·바닥에 들어간 가장 깊은 길이 (m, 0 = 밖).
static func depth(grip: Vector3, dir: Vector3, back: float, front: float, parts: Array) -> float:
	var worst := 0.0
	for k in POINTS:
		var p := grip + dir * lerpf(back, front, float(k) / (POINTS - 1))
		worst = maxf(worst, FLOOR - p.y)
		for c: Array in parts:
			var q := Geometry3D.get_closest_point_to_segment(p, c[0], c[1])
			worst = maxf(worst, float(c[2]) - p.distance_to(q))
	return worst


## 칸마다 고른 쪽 (세계 좌표). samples = [[gun, body], …]
static func choose(samples: Array) -> Array[Vector3]:
	var cand := PackedVector3Array()
	for i in DIRS:
		var y := 1.0 - 2.0 * (i + 0.5) / DIRS
		var r := sqrt(1.0 - y * y)
		cand.append(Vector3(cos(i * 2.399963) * r, y, sin(i * 2.399963) * r))
	var best: Array[PackedFloat32Array] = []
	var from: Array[PackedInt32Array] = []
	for s: Array in samples:
		var g: Array = s[0]
		var cost := PackedFloat32Array()
		var link := PackedInt32Array()
		cost.resize(DIRS + 1)
		link.resize(DIRS + 1)
		for i in DIRS + 1:  # 마지막 = 원래 쪽 그대로
			var dir: Vector3 = cand[i] if i < DIRS else g[1]
			var here := KEEP * dir.angle_to(g[1]) + DEEP * depth(g[0], dir, g[2], g[3], s[1])
			var low := 0.0
			if not best.is_empty():
				low = INF
				var last: PackedFloat32Array = best[-1]
				var was: Vector3 = samples[best.size() - 1][0][1]
				for j in DIRS + 1:
					var step := 1.0 - dir.dot(cand[j] if j < DIRS else was)
					var c := last[j] + TURN * step
					if c < low:
						low = c
						link[i] = j
			cost[i] = here + low
		best.append(cost)
		from.append(link)
	var out: Array[Vector3] = []
	var at := 0
	for i in DIRS + 1:
		if best[-1][i] < best[-1][at]:
			at = i
	for k in range(samples.size() - 1, -1, -1):
		out.append(cand[at] if at < DIRS else samples[k][0][1])
		at = from[k][at]
	out.reverse()
	return _soft(out)


## 고른 쪽 사이의 각진 걸음을 둥글린다 (앞뒤 두 칸 고르게).
static func _soft(v: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in v.size():
		var s := Vector3.ZERO
		for d in range(-2, 3):
			s += v[clampi(k + d, 0, v.size() - 1)]
		out.append(s.normalized() if s.length() > 0.1 else v[k])
	return out
