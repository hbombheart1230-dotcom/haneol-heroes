extends SkeletonModifier3D
## 재생 중인 동작 위에 몸을 잠깐 더 굽힌다 (맞는 순간, HeroCcReact): 윗몸 돌리기·허리 접기·무릎 꺾기. 0이면 꺼 둔다 (비용 0).
## 모델 공간 축으로 돌려서 뼈대마다 다른 뼈 축을 몰라도 된다. 모델은 +Z를 본다.

const SPINE: Array[StringName] = [&"Spine02", &"Spine01", &"Spine"]
const LEGS := [[&"LeftUpLeg", &"LeftLeg", &"LeftFoot"], [&"RightUpLeg", &"RightLeg", &"RightFoot"]]

## 활짝 펴기: [뼈, 그 자식, 몸 기준 쪽 (왼쪽 +x, 머리 쪽 +y)]. 뿌리에서 끝 차례.
const LIMBS := [[&"LeftArm", &"LeftForeArm", Vector2(0.85, 0.5)], [&"LeftForeArm", &"LeftHand", Vector2(0.85, 0.5)],
	[&"RightArm", &"RightForeArm", Vector2(-0.85, 0.5)], [&"RightForeArm", &"RightHand", Vector2(-0.85, 0.5)],
	[&"LeftUpLeg", &"LeftLeg", Vector2(0.55, -0.83)], [&"LeftLeg", &"LeftFoot", Vector2(0.55, -0.83)],
	[&"RightUpLeg", &"RightLeg", Vector2(-0.55, -0.83)], [&"RightLeg", &"RightFoot", Vector2(-0.55, -0.83)]]

## 라디안.
var twist := 0.0
var bend := 0.0
var knee := 0.0
## 팔다리를 활짝 편 정도 0~1.
var spread := 0.0
var _x := Vector3.RIGHT
var _y := Vector3.UP


## 뼈대에 붙인다. model = 모델 뿌리 (축을 재는 기준).
static func attach(model: Node3D, sk: Skeleton3D) -> Node:
	var m: SkeletonModifier3D = (load("res://scripts/art/live3d/live3d_body_bend.gd") as GDScript).new()
	m.name = "BodyBend"
	var b := Basis.IDENTITY
	var n: Node = sk
	while n != null and n != model and n is Node3D:
		b = (n as Node3D).transform.basis * b
		n = n.get_parent()
	var inv := b.orthonormalized().inverse()
	m._x = inv * Vector3.RIGHT
	m._y = inv * Vector3.UP
	m.active = false
	sk.add_child(m)
	return m


func set_bend(p_twist: float, p_bend: float, p_knee: float, p_spread: float = 0.0) -> void:
	twist = p_twist
	bend = p_bend
	knee = p_knee
	spread = p_spread
	active = twist != 0.0 or bend != 0.0 or knee != 0.0 or spread != 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if knee != 0.0:
		_knees(sk)
	for b in SPINE:
		var i := sk.find_bone(b)
		if bend != 0.0:
			_turn(sk, i, _x, bend / SPINE.size())
		if twist != 0.0:
			_turn(sk, i, _y, twist / SPINE.size())
	if spread > 0.0:
		_star(sk)


## 별 모양: 지금 몸통(골반 → 목, 오른 골반 → 왼 골반)을 기준으로 팔다리를 그 평면에 곧게 편다 (어떤 자세로 떠 있어도 같게).
func _star(sk: Skeleton3D) -> void:
	var hips := sk.find_bone(&"Hips")
	var neck := sk.find_bone(&"neck")
	var l := sk.find_bone(&"LeftUpLeg")
	var r := sk.find_bone(&"RightUpLeg")
	if hips < 0 or neck < 0 or l < 0 or r < 0:
		return
	var up := (sk.get_bone_global_pose(neck).origin - sk.get_bone_global_pose(hips).origin).normalized()
	var side := sk.get_bone_global_pose(l).origin - sk.get_bone_global_pose(r).origin
	side = (side - up * side.dot(up)).normalized()
	for m: Array in LIMBS:
		var b := sk.find_bone(m[0])
		var c := sk.find_bone(m[1])
		if b < 0 or c < 0:
			continue
		var g := sk.get_bone_global_pose(b)
		var now := (sk.get_bone_global_pose(c).origin - g.origin).normalized()
		var at: Vector2 = m[2]
		var want := (side * at.x + up * at.y).normalized()
		if now.dot(want) > 0.9999 or now.length_squared() < 0.5 or now.dot(want) < -0.999:
			continue
		g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, want), spread)) * g.basis
		sk.set_bone_global_pose(b, g)


## 무릎 꺾기: 허벅지는 앞으로, 정강이는 뒤로, 발은 땅에 평평하게 — 그만큼 엉덩이를 옮겨 두 발은 제자리.
func _knees(sk: Skeleton3D) -> void:
	var hips := sk.find_bone(&"Hips")
	if hips < 0:
		return
	var before := _feet(sk)
	for l: Array in LEGS:
		_turn(sk, sk.find_bone(l[0]), _x, -knee)
		_turn(sk, sk.find_bone(l[1]), _x, knee * 2.0)
		_turn(sk, sk.find_bone(l[2]), _x, -knee)
	var g := sk.get_bone_global_pose(hips)
	g.origin += before - _feet(sk)
	sk.set_bone_global_pose(hips, g)


## 두 발의 가운데 (뼈대 공간).
static func _feet(sk: Skeleton3D) -> Vector3:
	var sum := Vector3.ZERO
	for l: Array in LEGS:
		var b := sk.find_bone(l[2])
		if b >= 0:
			sum += sk.get_bone_global_pose(b).origin * 0.5
	return sum


static func _turn(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if bone < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(axis, angle) * g.basis
	sk.set_bone_global_pose(bone, g)
