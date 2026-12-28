class_name BranchBoltLayer
extends Node2D
## 번개 튐 보이기 + 박자 (BranchRuleBolt). 전장에 하나, 몸 바로 위 층(look.z, 예고 테 아래), 한 _draw.
## 튄 순간 적에서 적으로 붓 번개 한 획 (먹 그림자 + 옅은 보라), life초, 끝 40%는 굵기부터 사라짐.
## _physics_process가 BranchRuleBolt.tick을 불러 때가 된 튐을 넣는다 (피해·다음 튐은 동작 파일 몫).

const NAME := &"BranchBoltLayer"

static var instance: BranchBoltLayer
var _drawn := false


static func ensure(fx: Node) -> BranchBoltLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as BranchBoltLayer
	if l == null:
		l = BranchBoltLayer.new()
		l.name = NAME
		l.z_index = 5
		TickDelay.hold(l, fx.get_parent())  # 튀는 번개의 피해를 넣는다
		fx.get_parent().add_child(l)
	instance = l
	return l


func _physics_process(_delta: float) -> void:
	BranchRuleBolt.tick()


func _process(_delta: float) -> void:
	var now := EnemyAttack.now_sec()
	var s := BranchRuleBolt.strokes
	for i in range(s.size() - 1, -1, -1):
		var lk: BranchBoltLook = (s[i]["rule"] as BranchRuleBolt).look
		var age := now - float(s[i]["born"])
		if lk == null or age < 0.0 or age > lk.life:
			s.remove_at(i)
	var busy := not s.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	var now := EnemyAttack.now_sec()
	for h in BranchRuleBolt.strokes:
		var lk: BranchBoltLook = (h["rule"] as BranchRuleBolt).look
		if lk == null or lk.tex == null:
			continue
		var u := clampf((now - float(h["born"])) / maxf(lk.life, 0.001), 0.0, 1.0)
		var e := clampf((u - lk.erode_from) / maxf(1.0 - lk.erode_from, 0.001), 0.0, 1.0)
		var p := to_local(h["a"])
		var q := to_local(h["b"])
		var full := p.distance_to(q)
		var span := full - lk.edge_gap * 2.0  # 두 몸 가장자리 사이만 (몸통 위로 안 지나게, Codex 12-14)
		if span <= 4.0:
			continue
		var dir := (q - p) / full
		var th := lk.thick * (1.0 - e)
		var n := maxi(lk.dashes, 1)
		var piece := span / n
		draw_set_transform(p + dir * lk.edge_gap, dir.angle())
		for k in n:  # 짧게 끊긴 붓 획 (낙뢰 본 효과와 따로 읽히게)
			var x := piece * k
			var seg := piece * lk.dash_share
			draw_texture_rect(lk.tex, Rect2(Vector2(x, -th * 0.65), Vector2(seg, th * 1.3)), false, Color(lk.shade, lk.shade.a * (1.0 - e * e)))
			draw_texture_rect(lk.tex, Rect2(Vector2(x, -th * 0.5), Vector2(seg, th)), false, Color(lk.color, lk.color.a * (1.0 - e * e)))
	draw_set_transform(Vector2.ZERO)
