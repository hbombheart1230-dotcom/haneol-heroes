class_name BranchPoolLayer
extends Node2D
## 먹 옮겨 번짐 보이기 + 박자 (BranchRulePool). 바닥 층(BranchGround) 하나, 한 _draw. 옅은 먹 번짐 붓 자국.

const NAME := &"BranchPoolLayer"

static var instance: BranchPoolLayer
var _drawn := false


static func ensure(fx: Node) -> BranchPoolLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	instance = BranchGround.attach(fx, NAME, func() -> Node2D: return BranchPoolLayer.new()) as BranchPoolLayer
	return instance


func _physics_process(_delta: float) -> void:
	if not BranchRulePool.pools.is_empty():
		BranchRulePool.tick(get_tree().get_nodes_in_group(Enemy.GROUP))


func _process(_delta: float) -> void:
	var busy := not BranchRulePool.pools.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	var now := EnemyAttack.now_sec()
	for p in BranchRulePool.pools:
		var rule: BranchRulePool = p["rule"]
		var lk: BranchPoolLook = rule.look
		if lk == null or lk.tex == null:
			continue
		var age := now - float(p["born"])
		var whole := maxf(float(p["end"]) - float(p["born"]), 0.01)
		var e := clampf((age / whole - lk.erode_from) / maxf(1.0 - lk.erode_from, 0.001), 0.0, 1.0)
		var r := float(rule.v(&"radius")) * lk.draw_scale * clampf(age / maxf(lk.open_time, 0.001), 0.3, 1.0)
		draw_set_transform(to_local(p["pos"]), float(p["born"]) * 7.0)  # 웅덩이마다 다른 각 (붓 자국 같지 않게)
		draw_texture_rect(lk.tex, Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0), false, Color(lk.color, lk.color.a * (1.0 - e)))
	draw_set_transform(Vector2.ZERO)
