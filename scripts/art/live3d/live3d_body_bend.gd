extends SkeletonModifier3D
## 재생 중인 동작 위에 몸을 잠깐 더 굽힌다 (맞는 순간, HeroCcReact): 윗몸 돌리기·허리 접기·무릎 꺾기. 0이면 꺼 둔다 (비용 0).
## 모델 공간 축으로 돌려서 뼈대마다 다른 뼈 축을 몰라도 된다. 모델은 +Z를 본다.

const SPINE: Array[StringName] = [&"Spine02", &"Spine01"]
const LEGS := [[&"LeftUpLeg", &"LeftLeg", &"LeftFoot"], [&"RightUpLeg", &"RightLeg", &"RightFoot"]]

## 라디안.
var twist := 0.0
var bend := 0.0
var knee := 0.0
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


func set_bend(p_twist: float, p_bend: float, p_knee: float) -> void:
	twist = p_twist
	bend = p_bend
	knee = p_knee
	active = twist != 0.0 or bend != 0.0 or knee != 0.0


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
