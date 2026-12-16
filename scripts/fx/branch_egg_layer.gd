class_name BranchEggLayer
extends Node2D
## 알 낳기 보이기 + 박자 (BranchRuleEgg). 바닥 층(BranchGround) 하나, 한 _draw. 알은 작은 먹 점, 깨기 직전 흔들림.

const NAME := &"BranchEggLayer"

static var instance: BranchEggLayer
var _drawn := false


static func ensure(fx: Node) -> BranchEggLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	instance = BranchGround.attach(fx, NAME, func() -> Node2D: return BranchEggLayer.new()) as BranchEggLayer
	return instance


func _physics_process(_delta: float) -> void:
	if not BranchRuleEgg.eggs.is_empty():
		BranchRuleEgg.tick(get_tree())


func _process(_delta: float) -> void:
	var busy := not BranchRuleEgg.eggs.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	var now := EnemyAttack.now_sec()
	for g in BranchRuleEgg.eggs:
		var lk: BranchEggLook = (g["rule"] as BranchRuleEgg).look
		if lk == null or lk.tex == null:
			continue
		var u := clampf((now - float(g["born"])) / maxf(float(g["at"]) - float(g["born"]), 0.01), 0.0, 1.0)
		var w := clampf((u - lk.wobble_from) / maxf(1.0 - lk.wobble_from, 0.001), 0.0, 1.0)
		draw_set_transform(to_local(g["pos"]), sin(u * 40.0) * lk.wobble * w)
		draw_texture_rect(lk.tex, Rect2(-lk.size * 0.5, lk.size), false, lk.color)
	draw_set_transform(Vector2.ZERO)
