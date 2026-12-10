class_name Lifetime
extends Node
## 정해진 시간 뒤 대상을 조용히 지운다 (EnemyData.lifetime: 우두머리가 세운 방패벽). 생성기 자식으로 둬서
## 손으로 굴리는 시뮬(BossSim)도 같은 틱으로 센다.

var target: Node
var left: float = 0.0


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
		target.queue_free()
		queue_free()
