extends SkeletonModifier3D
## 머리 잡기 (12-25 사용자 "머리 건들거리는 것 고치고"): 재생 중인 동작 위에서 머리가 몸 앞을 보게 — 돌아감·숙임·기움을 keep 배로 줄이고
## 남은 것도 smooth초로 걸러 조각이 바뀔 때 튀지 않게. 목과 머리가 반씩 나눠 돌아 목이 꺾이지 않는다. 몸·팔·다리는 그대로.
## 몸이 스스로 눕고 구르는 동작(맞음·쓰러짐·구르기·승리)은 끈다 (data.head_on에 있는 것만). 켜기: Live3DHeroData.head_keep < 1.

const FADE := 0.12  # 켜지고 꺼지는 초

var keys := PackedStringArray()
var keep := 1.0
var smooth := 0.08
var _on := 1.0
var _w := 1.0
var _q := Quaternion.IDENTITY
var _fresh := true


static func attach(sk: Skeleton3D, d: Live3DHeroData) -> Node:
	var m: SkeletonModifier3D = (load("res://scripts/art/live3d/live3d_head_steady.gd") as GDScript).new()
	m.name = "HeadSteady"
	m.keys = d.head_on
	m.keep = d.head_keep
	m.smooth = d.head_smooth
	sk.add_child(m)
	return m


## 지금 몸 동작에서 머리를 잡나. snap = 몸도 섞지 않고 바로 바뀜 (맞아 날아감): 머리도 바로 놓는다.
func follow(anim: String, snap: bool = false) -> void:
	_on = 1.0 if holds(anim, keys) else 0.0
	if snap and _on == 0.0:
		_w = 0.0


static func holds(anim: String, p_keys: PackedStringArray) -> bool:
	for k in p_keys:
		if anim.begins_with(k):
			return true
	return false


## 순수: 이번 틀의 머리 (쉬는 자세에서 돌아간 만큼). was = 지난 틀 것.
static func steady(was: Quaternion, now: Quaternion, p_keep: float, p_smooth: float, delta: float) -> Quaternion:
	return was.slerp(Quaternion.IDENTITY.slerp(now, p_keep), 1.0 - exp(-delta / maxf(p_smooth, 0.0001)))


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	var head := sk.find_bone(&"Head") if sk else -1
	if head < 0:
		return
	_w = move_toward(_w, _on, delta / FADE)
	var g := sk.get_bone_global_pose(head)
	var now := (g.basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse()).get_rotation_quaternion()
	_q = Quaternion.IDENTITY.slerp(now, keep) if _fresh else steady(_q, now, keep, smooth, delta)
	_fresh = false
	if _w <= 0.0:
		return
	var turn := Quaternion.IDENTITY.slerp(_q * now.inverse(), _w)
	var neck := sk.find_bone(&"neck")
	if neck >= 0:
		var n := sk.get_bone_global_pose(neck)
		n.basis = Basis(Quaternion.IDENTITY.slerp(turn, 0.5)) * n.basis
		sk.set_bone_global_pose(neck, n)
	var at := sk.get_bone_global_pose(head).origin
	sk.set_bone_global_pose(head, Transform3D(Basis(turn) * g.basis, at))
