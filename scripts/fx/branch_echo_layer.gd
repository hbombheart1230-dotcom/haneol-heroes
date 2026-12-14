class_name BranchEchoLayer
extends Node2D
## 되울림 보이기 + 박자 (BranchRuleEcho). 전장에 하나, 몸 아래 층, 한 _draw. 소리 물결 = 끊긴 붓 호 몇 개가 반경까지 퍼지고
## 끝 40%는 굵기부터 사라진다 (온 고리·채움 없음 → 적 예고와 다르게). _physics_process가 BranchRuleEcho.tick (판정은 동작 몫).

const NAME := &"BranchEchoLayer"

static var instance: BranchEchoLayer
var _drawn := false


static func ensure(fx: Node) -> BranchEchoLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as BranchEchoLayer
	if l == null:
		l = BranchEchoLayer.new()
		l.name = NAME
		l.z_index = -1
		fx.get_parent().add_child(l)
	instance = l
	return l


func _physics_process(_delta: float) -> void:
	if not BranchRuleEcho.pending.is_empty():
		BranchRuleEcho.tick(get_tree().get_nodes_in_group(Enemy.GROUP))


func _process(_delta: float) -> void:
	var now := EnemyAttack.now_sec()
	var rs := BranchRuleEcho.rings
	for i in range(rs.size() - 1, -1, -1):
		var lk: BranchEchoLook = (rs[i]["rule"] as BranchRuleEcho).look
		var age := now - float(rs[i]["born"])
		if lk == null or age < 0.0 or age > lk.life:
			rs.remove_at(i)
	var busy := not rs.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	var now := EnemyAttack.now_sec()
	for h in BranchRuleEcho.rings:
		var lk: BranchEchoLook = (h["rule"] as BranchRuleEcho).look
		if lk == null or lk.tex == null:
			continue
		z_index = lk.z
		var u := clampf((now - float(h["born"])) / maxf(lk.life, 0.001), 0.0, 1.0)
		var e := clampf((u - lk.erode_from) / maxf(1.0 - lk.erode_from, 0.001), 0.0, 1.0)
		var r := float(h["r"]) * lerpf(lk.grow_from, 1.0, minf(u * 2.0, 1.0))
		var th := lk.thick * (1.0 - e)
		var col := Color(lk.color, lk.color.a * (1.0 - e * e))
		var c := to_local(h["pos"])
		var n := maxi(lk.arcs, 1)
		for k in n:
			var mid := TAU * (k + 0.5 * u) / n  # 호가 조금씩 돈다 (소리 결)
			var arc_len := TAU * r * lk.arc_share / n
			draw_set_transform(c + Vector2.from_angle(mid) * r, mid + PI * 0.5)
			draw_texture_rect(lk.tex, Rect2(Vector2(-arc_len * 0.5, -th * 0.5), Vector2(arc_len, th)), false, col)
	draw_set_transform(Vector2.ZERO)
