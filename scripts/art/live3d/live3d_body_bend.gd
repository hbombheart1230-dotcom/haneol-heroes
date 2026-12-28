extends SkeletonModifier3D
## 재생 중인 동작 위에 몸을 잠깐 더 굽힌다 (맞는 순간, HeroCcReact): 윗몸 돌리기·허리 접기·무릎 꺾기. 0이면 꺼 둔다 (비용 0).
## 모델 공간 축으로 돌려서 뼈대마다 다른 뼈 축을 몰라도 된다. 모델은 +Z를 본다.

const SPINE: Array[StringName] = [&"Spine02", &"Spine01", &"Spine"]
const HEAD: Array[StringName] = [&"neck", &"Head"]
const HORSE_NECK: Array[StringName] = [&"Horse_Neck1", &"Horse_Neck2", &"Horse_Neck3", &"Horse_Head"]
const HORSE_SHARE := 0.8  ## 말 목이 기우는 몫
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
## 맞은 적장의 기울기 (set_lean): 모델 축 × 라디안, 어깨 돌기, 앞으로 숙임, 머리가 더 넘어가는 몫.
var belly := 0.0  ## 부푼 배 0~1+ (오이당 배 튕기기 29): 아래 척추 둘만 둥글게 커지고 앞으로 나온다. 가슴·팔·다리는 그대로.
var _lean := Vector3.ZERO
var _lean_twist := 0.0
var _dip := 0.0
var _head := 0.0
var _inv := Basis.IDENTITY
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
	m._inv = inv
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
	_wake()


## 돌릴 척추가 있나 (셋 가운데 둘 이상 — 가운데 뼈가 빠진 몸이 셋 있다).
static func has_spine(sk: Skeleton3D) -> bool:
	return SPINE.filter(func(b: StringName) -> bool: return sk.find_bone(b) >= 0).size() >= 2


## lean = 넘어가는 축 × 라디안 (모델 공간).
func set_lean(lean: Vector3, p_twist: float, dip: float, head: float) -> void:
	_lean = _inv * lean
	_lean_twist = p_twist
	_dip = dip
	_head = head
	_wake()


func set_belly(k: float) -> void:
	if k != belly:
		belly = k
		_wake()


func _wake() -> void:
	active = belly != 0.0 or twist != 0.0 or bend != 0.0 or knee != 0.0 or spread != 0.0 or _lean != Vector3.ZERO or _dip != 0.0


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
	if _lean != Vector3.ZERO or _dip != 0.0:
		_sway(sk)
	if spread > 0.0:
		_star(sk)
	if belly != 0.0:
		_swell(sk)


## 배가 부풂: 배 뼈 둘을 모델의 옆·앞뒤로 키우고 앞으로 내민다. 그 위 (가슴·팔·머리)는 제자리·제 크기로 되돌린다.
func _swell(sk: Skeleton3D) -> void:
	var chest := sk.find_bone(SPINE[2])
	if chest < 0:
		return
	var keep := sk.get_bone_global_pose(chest)
	var hips := sk.find_bone(&"Hips")
	var high := absf((keep.origin - sk.get_bone_global_pose(hips).origin).dot(_y)) if hips >= 0 else 0.0
	var front := _inv * Vector3.BACK
	var wide := Basis(_x, _y, front) * Basis.from_scale(Vector3(1.0 + 0.55 * belly, 1.0 + 0.2 * belly, 1.0 + 0.9 * belly)) * Basis(_x, _y, front).inverse()
	for b in [SPINE[0], SPINE[1]]:
		var i := sk.find_bone(b)
		if i < 0:
			continue
		var g := sk.get_bone_global_pose(i)
		g = Transform3D(wide * g.basis.orthonormalized().scaled_local(keep.basis.get_scale()), g.origin + front * high * 0.45 * belly)
		sk.set_bone_global_pose(i, g)
	sk.set_bone_global_pose(chest, keep)


## 윗몸이 척추 셋에 나눠 넘어가고 (어깨는 그쪽으로 돌고) 머리는 조금 더.
func _sway(sk: Skeleton3D) -> void:
	var a := _lean.length()
	var axis := _lean / a if a > 0.0 else Vector3.UP
	var n := 0
	for b in SPINE:
		n += int(sk.find_bone(b) >= 0)
	for b in SPINE:
		var i := sk.find_bone(b)
		_turn(sk, i, axis, a / maxi(n, 1))
		_turn(sk, i, _y, _lean_twist / maxi(n, 1))
		_turn(sk, i, _x, _dip / maxi(n, 1))
	for b in HEAD:
		var i := sk.find_bone(b)
		_turn(sk, i, axis, a * _head / HEAD.size())
		_turn(sk, i, _x, _dip * _head / HEAD.size())
	_horse_nod(sk, axis, a)


## 말 탄 몸: 말의 목과 머리도 같은 쪽으로 움찔한다. 목뼈가 저마다 뿌리라 첫 목뼈를 축으로 함께 돌린다.
func _horse_nod(sk: Skeleton3D, axis: Vector3, a: float) -> void:
	var root := sk.find_bone(HORSE_NECK[0])
	if root < 0:
		return
	var pivot := sk.get_bone_global_pose(root).origin
	var turn := Basis(axis, a * HORSE_SHARE) * Basis(_x, _dip * HORSE_SHARE)
	for b in HORSE_NECK:
		var i := sk.find_bone(b)
		if i >= 0:
			var g := sk.get_bone_global_pose(i)
			sk.set_bone_global_pose(i, Transform3D(turn * g.basis, pivot + turn * (g.origin - pivot)))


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
