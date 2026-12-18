class_name FxPool
extends RefCounted
## 다 쓴 효과 노드를 지우지 않고 숨겨 두었다가 다시 쓴다 (12-18 큰 타격 프레임 튐: 맞을 때마다 GPUParticles2D·Timer를
## 새로 만들고 지우던 비용, S20 튀는 프레임 노드 741 대 531). 겉모습은 그대로: 새로 만든 것과 같은 값을 다시 넣고 처음부터 튼다.
## 판이 바뀌어 장면과 함께 풀린 노드는 꺼낼 때 버린다.

static var _free := {}


## key 풀에서 다시 쓸 노드 하나 (없으면 null).
static func take(key: StringName) -> Node:
	var arr: Array = _free.get(key, [])
	while not arr.is_empty():
		var n: Variant = arr.pop_back()
		if is_instance_valid(n) and not (n as Node).is_queued_for_deletion() and (n as Node).is_inside_tree():
			return n
	return null


## 다 쓴 노드를 돌려준다. 풀이 cap만큼 차 있으면 지운다.
static func give(key: StringName, n: Node, cap: int) -> void:
	if n == null or not is_instance_valid(n):
		return
	var arr: Array = _free.get_or_add(key, [])
	if arr.size() >= cap or not n.is_inside_tree():
		n.queue_free()
		return
	arr.append(n)


static func size(key: StringName) -> int:
	return (_free.get(key, []) as Array).size()


static func clear() -> void:
	_free.clear()
