class_name Live3DBonePoints
extends RefCounted
## 실시간 3D 적의 뼈 자리를 2D 노드 자리로 (EmberCracks·GiantAura 공용, 12-20).
## 뼈의 3D 자리 → 3D 화면 px (Live3DRig.screen_px) → 몸 그림 안 자리 → 그 노드 자리 (BladeTrailFx와 같은 길).

var rig: Node
var names: PackedStringArray
## 이름 차례의 뼈 번호 (없는 뼈 = -1).
var ids: PackedInt32Array = PackedInt32Array()
var _skel: Skeleton3D


func _init(r: Node = null, bone_names: PackedStringArray = PackedStringArray()) -> void:
	rig = r
	names = bone_names


## 숨겨 둔 리그를 다시 쓸 때 (WARM_RIG): 뼈대를 다시 찾는다.
func rebind(r: Node) -> void:
	rig = r
	_skel = null


## 뼈대를 찾았나 (처음 한 번 찾는다). 이름 중 하나라도 있으면 true.
func ready() -> bool:
	if is_instance_valid(_skel):
		return not ids.is_empty()
	var pivot := MetaRef.valid(rig.get("pivot") if is_instance_valid(rig) else null) as Node
	if pivot == null:
		return false
	var found: Array = pivot.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return false
	_skel = found[0]
	ids = PackedInt32Array()
	for n in names:
		ids.append(_skel.find_bone(n))
	return not ids.is_empty()


## i번째 뼈의 3D 화면 px.
func px(i: int) -> Vector2:
	var p := (_skel.global_transform * _skel.get_bone_global_pose(ids[i])).origin
	return rig.call("screen_px", p)


## 3D 화면 px → 몸 그림 안 자리 → node 자리.
func to_node(node: Node2D, e: Enemy, at_px: Vector2) -> Vector2:
	var sp := e.sprite
	var vp := MetaRef.valid(rig.get("viewport")) as SubViewport
	var vs := Vector2(vp.size) if vp else Vector2.ZERO
	var local := at_px - vs * 0.5 + sp.offset
	if sp.flip_h:
		local.x = -local.x
	return node.to_local(sp.global_transform * local)


## 3D 화면 px 1이 node에서 몇 px인가 (몸 그림 배율).
static func px_scale(node: Node2D, e: Enemy) -> float:
	return absf(e.sprite.global_transform.get_scale().x) / maxf(absf(node.global_transform.get_scale().x), 0.0001)
