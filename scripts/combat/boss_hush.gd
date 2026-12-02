class_name BossHush
extends RefCounted
## 우두머리 큰 한 방 동안 다른 적은 새 공격을 시작하지 않는다 (BossHushData). EnemySetup이 우두머리 아닌 적의
## EnemyAttack.hush_hold에 걸고, 무리 일제 사격(FormationBrain.why_not)·북 박자(DrumVolley)도 같은 것을 본다.

const DATA := preload("res://data/combat/boss_hush.tres")


## 적 e가 지금 새 공격을 시작하면 안 되는가.
static func holds(e: Enemy, data: BossHushData = DATA) -> bool:
	if data == null or not data.enabled or not is_instance_valid(e) or e.data == null or e.data.is_boss:
		return false
	if not data.include_trash and e.data.boss_feel == null and not e.data.is_elite:
		return false
	for n in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b == null or b == e or not b.data or not b.data.is_boss or b.health == null or b.health.is_dead():
			continue
		if data.radius > 0.0 and b.global_position.distance_to(e.global_position) > data.radius:
			continue
		if big_tell(b, data):
			return true
	return false


## 우두머리 b가 큰 한 방을 겨누는 중인가 (또는 친 뒤 tail초 안).
static func big_tell(b: Enemy, data: BossHushData = DATA) -> bool:
	var a := b.attack
	if a == null or a.data == null or not BigHit.is_big(a.data) or not BigHit.applies_to(b):
		return false
	if a.state == EnemyAttack.State.WINDUP:
		return true
	return data.tail > 0.0 and a.state != EnemyAttack.State.READY and a.since_strike() < data.tail
