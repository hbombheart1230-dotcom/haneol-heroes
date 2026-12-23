extends SkeletonModifier3D
## 재생 중인 동작 위에 몸을 잠깐 더 굽힌다 (맞는 순간, HeroCcReact): 윗몸 돌리기·허리 접기·무릎 꺾기. 0이면 꺼 둔다 (비용 0).
## 모델 공간 축으로 돌려서 뼈대마다 다른 뼈 축을 몰라도 된다. 모델은 +Z를 본다.

const SPINE: Array[StringName] = [&"Spine02", &"Spine01", &"Spine"]
const PUFF_AT: Array[float] = [0.75, 1.0, 0.9, 0.45]  ## 골반 · 배 · 명치 · 가슴이 부푸는 몫
const HEAD: Array[StringName] = [&"neck", &"Head"]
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
var _lean := Vector3.ZERO
var _lean_twist := 0.0
var _dip := 0.0
var _head := 0.0
## 배가 부푼 정도 (set_puff): 척추 뼈만 앞·옆으로 불리고 팔·목·머리는 제자리. 1 = 두 배쯤.
var puff := 0.0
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


func set_puff(v: float) -> void:
	puff = v
	_wake()


func _wake() -> void:
	active = puff != 0.0 or twist != 0.0 or bend != 0.0 or knee != 0.0 or spread != 0.0 or _lean != Vector3.ZERO or _dip != 0.0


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
	if puff != 0.0:
		_inflate(sk)


## 배 부풀리기: 척추 셋에 (가운데가 가장 크게) 앞뒤·좌우 배율을 주고 앞으로 내민다. 자식 뼈는 원래 자리로 되돌려 몸통 살만 늘어난다.
func _inflate(sk: Skeleton3D) -> void:
	var hips := sk.find_bone(&"Hips")
	var neck := sk.find_bone(&"neck")
	if hips < 0 or neck < 0:
		return
	var tall := sk.get_bone_global_pose(hips).origin.distance_to(sk.get_bone_global_pose(neck).origin)
	var axes := Basis(_x, _y, _inv * Vector3.BACK)
	var kept := {}
	var spine: Array[int] = []
	for b: StringName in [&"Hips", SPINE[0], SPINE[1], SPINE[2]]:  # 뿌리에서 위로
		var i := sk.find_bone(b)
		if i >= 0:
			spine.append(i)
			kept[i] = sk.get_bone_global_pose(i)
			for c in sk.get_bone_children(i):
				kept[c] = sk.get_bone_global_pose(c)
	for n in spine.size():
		var k := puff * PUFF_AT[mini(n, 3)]
		var g: Transform3D = kept[spine[n]]
		g.basis = axes * Basis.from_scale(Vector3(1.0 + 0.75 * k, 1.0 + 0.2 * k, 1.0 + 0.95 * k)) * axes.inverse() * g.basis
		g.origin += axes.z * tall * 0.2 * k
		sk.set_bone_global_pose(spine[n], g)
	for c: int in kept:
		if not spine.has(c):
			sk.set_bone_global_pose(c, kept[c])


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
