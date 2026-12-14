class_name BranchStarsLayer
extends Node2D
## 별 잇기 보이기 + 박자 (BranchRuleStars). 전장에 하나, 몸 아래 층, 한 _draw. 작은 먹 별 + 별 사이 가늘고 옅은 먹 선
## (적을 가리지 않게, 메인 12-14). 별은 끝 40%에 작아지며 사라진다. _physics_process가 BranchRuleStars.tick (판정은 동작 몫).

const NAME := &"BranchStarsLayer"

static var instance: BranchStarsLayer
var _drawn := false


static func ensure(fx: Node) -> BranchStarsLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as BranchStarsLayer
	if l == null:
		l = BranchStarsLayer.new()
		l.name = NAME
		l.z_index = -1
		fx.get_parent().add_child(l)
	instance = l
	return l


func _physics_process(_delta: float) -> void:
	if not BranchRuleStars.stars.is_empty():
		BranchRuleStars.tick(get_tree().get_nodes_in_group(Enemy.GROUP))


func _process(_delta: float) -> void:
	var busy := not BranchRuleStars.stars.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	if BranchRuleStars.stars.is_empty():
		return
	var now := EnemyAttack.now_sec()
	for sg in BranchRuleStars.segments():
		var lk: BranchStarsLook = (sg[2] as BranchRuleStars).look
		if lk == null or lk.line_tex == null:
			continue
		z_index = lk.z
		var a := to_local(sg[0])
		var b := to_local(sg[1])
		var d := b - a
		draw_set_transform((a + b) * 0.5, d.angle())
		draw_texture_rect(lk.line_tex, Rect2(Vector2(-d.length() * 0.5, -lk.line_px * 0.5), Vector2(d.length(), lk.line_px)), false,
			lk.line_color)
	for s in BranchRuleStars.stars:
		var lk: BranchStarsLook = (s["rule"] as BranchRuleStars).look
		if lk == null or lk.star_tex == null:
			continue
		var whole := maxf(float(s["end"]) - float(s["born"]), 0.01)
		var u := clampf((now - float(s["born"])) / whole, 0.0, 1.0)
		var e := clampf((u - lk.erode_from) / maxf(1.0 - lk.erode_from, 0.001), 0.0, 1.0)
		var sz := lk.star_px * (1.0 - e * 0.7)
		draw_set_transform(to_local(s["pos"]), 0.0)
		draw_texture_rect(lk.star_tex, Rect2(Vector2(-sz, -sz) * 0.5, Vector2(sz, sz)), false, Color(lk.star_color, lk.star_color.a * (1.0 - e * e)))
	draw_set_transform(Vector2.ZERO)
