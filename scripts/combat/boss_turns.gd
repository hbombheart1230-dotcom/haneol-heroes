class_name BossTurns
extends RefCounted
## 대장이 둘 이상일 때 (적장 사냥의 대장 둘 칸): 화면 전체를 쓰는 수 (모용희 눈보라, BossDebuffData.alone_only)를 끄는 데 쓴다.
## 대장이 하나인 보통 판에서는 늘 빈 목록 = 지금 그대로.


## e 말고 살아 있는 대장들.
static func others(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if e == null or not is_instance_valid(e) or not e.is_inside_tree():
		return out
	for n in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b and b != e and b.data and b.data.is_boss and b.health and not b.health.is_dead() and not b.is_queued_for_deletion():
			out.append(b)
	return out
