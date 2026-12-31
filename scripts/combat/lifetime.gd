class_name Lifetime
extends Node
## 정해진 시간 뒤 대상을 조용히 지운다 (EnemyData.lifetime: 우두머리가 세운 방패벽). 생성기 자식으로 둬서
## 손으로 굴리는 시뮬(BossSim)도 같은 틱으로 센다.

var target: Node
var left: float = 0.0
## 참이면 지울 때 적의 군대별 흩어짐 모양 (Feedback.enemy_dissolved) — 쏘고 물러나는 철포 줄.
var dissolve := false


static func attach(parent: Node, t: Node, seconds: float) -> Lifetime:
	var l := Lifetime.new()
	l.target = t
	l.left = seconds
	parent.add_child(l)
	return l


func _physics_process(delta: float) -> void:
	left -= delta
	if not is_instance_valid(target):
		queue_free()
		return
	if left <= 0.0:
		var en := MetaRef.valid(target) as Enemy
		if en and GallopRun.data_of(en) != null and not en.health.is_dead():  # 기마는 툭 사라지지 않고 달려 나간다. 이미 내달린 돌진은 마치고, 띄워지거나 묶였으면 풀린 뒤에
			if en.is_charging() or en.is_stunned():
				return
			EnemyRetreat.ride_off(en)
			queue_free()
			return
		if dissolve and en:
			Feedback.enemy_dissolved(en)
		target.queue_free()
		queue_free()
