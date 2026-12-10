class_name TelegraphTop
extends RefCounted
## 예고 테두리만 영웅 기술 효과 위 층으로 (색 규칙 B, TelegraphRim·LaneStrike와 같은 절대 z = EnemyAIData.telegraph_rim_z).
## 채움(번짐)은 예고 노드 자리(바닥)에 그대로 두고, 테는 이 자식 노드에서 그린다. 변형·투명도는 부모를 따른다.
## 우두머리 예고(BossMark·BossChaseDash)가 큰 반격 그림(z 5)에 덮여 안 보이던 것 (관리 표 counter-18.1, 12-08).


## 부모 아래에 테 층을 만들어 붙인다. 부모가 다시 그릴 때 함께 다시 그리게 redraw(부모, 테)를 쓴다.
static func attach(parent: Node2D, draw_rim: Callable, node_name: String = "TopRim") -> Node2D:
	var n := Node2D.new()
	n.name = node_name
	n.z_as_relative = false
	n.z_index = Enemy.ai_data().telegraph_rim_z
	n.draw.connect(draw_rim)
	parent.add_child(n)
	return n


static func redraw(parent: CanvasItem, rim: CanvasItem) -> void:
	parent.queue_redraw()
	if is_instance_valid(rim):
		rim.queue_redraw()
