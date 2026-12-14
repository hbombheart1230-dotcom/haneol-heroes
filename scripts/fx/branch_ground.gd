class_name BranchGround
extends RefCounted
## 갈래 규칙의 바닥 그림 층(갈라짐·되울림·별 잇기)을 붙이는 자리: Arena 안 낮은 체력 먹빛 바로 뒤 (charge_buildup_fx와 같은 자리).
## 바닥 위 · 무대 위험 예고(적 빨간 예고)와 몸 아래 — 예고가 늘 위에 보인다 (메인 12-14 주의 3). Arena가 없으면 fx 옆.


## fx(FxLayer) 옆 전장에서 name 층을 찾고, 없으면 make()로 만들어 붙인다.
static func attach(fx: Node, name: StringName, make: Callable) -> Node2D:
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var arena := fx.get_parent().get_node_or_null("Arena")
	var host: Node = arena if arena else fx.get_parent()
	var l := host.get_node_or_null(NodePath(String(name))) as Node2D
	if l:
		return l
	l = make.call()
	l.name = name
	l.z_index = 0
	host.add_child(l)
	var low := arena.get_node_or_null("LowHpVignette") if arena else null
	if low:
		arena.move_child(l, low.get_index() + 1)
	return l
