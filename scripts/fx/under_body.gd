class_name UnderBody
extends Node2D
## 대장의 자식이면서 자리는 전장 좌표인 칸 (30): 붓 획을 큰 발밑 그늘·늪 위, 몸 그림 아래에 긋는다 (바닥 층에 두면 거인의 그늘에 묻힌다 — BossHitFx.play와 같은 까닭).
## 몸이 움직이거나 어두워져도 획은 제자리에서 제 색으로.


static func of(e: Enemy) -> UnderBody:
	var n := e.get_node_or_null(^"UnderBody") as UnderBody
	if n == null:
		n = UnderBody.new()
		n.name = "UnderBody"
		e.add_child(n)
		e.move_child(n, 0)
	n._process(0.0)
	return n


## n(같은 대장의 자식)을 획 바로 위로: 튀는 조각이 제 획에 가리지 않게.
static func above(e: Enemy, n: Node) -> void:
	var u: Node = e.get_node_or_null(^"UnderBody") if e else null
	if u and n and n.get_parent() == e:
		e.move_child(n, u.get_index() + (0 if n.get_index() < u.get_index() else 1))


func _process(_delta: float) -> void:
	global_transform = Transform2D.IDENTITY
	var m := (get_parent() as CanvasItem).modulate
	modulate = Color(1.0 / maxf(m.r, 0.01), 1.0 / maxf(m.g, 0.01), 1.0 / maxf(m.b, 0.01), 1.0 / maxf(m.a, 0.01))
