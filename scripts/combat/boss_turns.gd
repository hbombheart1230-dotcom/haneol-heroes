class_name BossTurns
extends RefCounted
## 대장이 둘 이상일 때의 차례 (적장 사냥에서 대장 둘이 같이 온다, 메인 12-24): 필살은 한꺼번에 하나.
##  - 한 대장이 필살 중 (외침부터 쓰러짐 창 끝, 답 창 포함)이면 다른 대장은 새 예고를 띄우지 않고 기다린다.
##  - 한 대장이 필살 중이거나 디버프로 영웅을 붙들고 있으면 다른 대장의 필살·디버프는 그 뒤로 미뤄진다 (같은 줄).
## 대장이 하나인 보통 판에서는 늘 거짓 = 지금 그대로. 중장은 BossHush가 이미 대장의 큰 예고 동안 멈춘다.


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


## 다른 대장이 필살 중인가: 이 대장은 새 예고를 띄우지 않는다.
static func pilsal_elsewhere(e: Enemy) -> bool:
	for b in others(e):
		if BossBigBeat.active(b) or BossPilsalAnswer.answering(b):
			return true
	return false


## 이 대장의 필살·디버프가 기다려야 하나: 다른 대장이 필살 중이거나 디버프로 영웅을 붙들고 있다.
static func big_waits(e: Enemy) -> bool:
	for b in others(e):
		if BossBigBeat.active(b) or BossPilsalAnswer.answering(b) or BossDebuff.busy(b):
			return true
	return false
