class_name PathWallTell
extends Node2D
## 경복궁 막아 두기 예고 (BossBinds.tell): 돌진 예고 동안 길 양옆 벽이 설 자리에 먹 그림자 기둥. 빨강 아님 (빨강은 공격 예고 띠에만).
## 예고가 끝나거나 끊기면 스스로 사라진다.

var enemy: Enemy
var attack_data: EnemyAttackData
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(enemy) or enemy.attack == null or enemy.attack.data != attack_data \
			or enemy.attack.state != EnemyAttack.State.WINDUP:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(enemy) or enemy.attack == null:
		return
	var a := enemy.attack
	var k := clampf(1.0 - LateStop.left(a) / maxf(a.data.windup, 0.01), 0.0, 1.0)  # 예고가 끝날수록 진하게
	var col := Color(attack_data.path_wall_tell, attack_data.path_wall_tell.a * (0.35 + 0.65 * k))
	for at in BossBinds.wall_spots(a, attack_data, BossBinds.wall_reach(enemy, attack_data)):  # 벽과 같은 자리 (잘린 돌진)
		var p := to_local(at)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
		InkPaint.wash(self, Vector2.ZERO, 26.0, col)  # 기둥 밑 먹 번짐 (붓 그림만, 기본 도형 금지 12-02)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if k > 0.05:
			InkPaint.tail(self, p, Vector2.UP, 46.0 * k, 10.0, col)  # 솟아오르는 기둥 (끝이 빠지는 붓 획)
