class_name BranchCrackLayer
extends Node2D
## 땅 갈라짐 보이기 + 박자 (BranchRuleCrack). 전장(FxLayer 옆)에 하나, 몸 아래 층(look.z), 한 _draw에서 모두 붓 획으로.
## 시간 순서: 광개토 앞에서 끝으로 금이 달려 나가고(open_time), 남는 동안 그대로, 끝 40%는 굵기부터 마르듯 사라진다.
## _physics_process가 BranchRuleCrack.tick을 불러 줄에 닿은 졸병을 휘청하게 한다 (판정은 동작 파일 몫).

const NAME := &"BranchCrackLayer"

static var instance: BranchCrackLayer
var _drawn := false


static func ensure(fx: Node) -> BranchCrackLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as BranchCrackLayer
	if l == null:
		l = BranchCrackLayer.new()
		l.name = NAME
		l.z_index = -1
		fx.get_parent().add_child(l)
	instance = l
	return l


func _physics_process(_delta: float) -> void:
	BranchRuleCrack.tick(get_tree().get_nodes_in_group(Enemy.GROUP) if not BranchRuleCrack.live.is_empty() else [])


func _process(_delta: float) -> void:
	var busy := not BranchRuleCrack.live.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	var now := EnemyAttack.now_sec()
	for c in BranchRuleCrack.live:
		var rule: BranchRuleCrack = c["rule"]
		var lk := rule.look
		if lk == null or lk.tex == null:
			continue
		z_index = lk.z
		var born := float(c["born"])
		var surge: bool = (c as Dictionary).has("surge")
		var whole := maxf(float(c["end"]) - (float(c["surge"]) if surge else born), 0.01)
		var u := clampf((now - (float(c["surge"]) if surge else born)) / whole, 0.0, 1.0)
		var e := clampf((u - lk.erode_from) / maxf(1.0 - lk.erode_from, 0.001), 0.0, 1.0)
		var open := clampf((now - born) / maxf(lk.open_time, 0.001), 0.0, 1.0)
		var th := lk.thick * (lk.surge_thick if surge else 1.0) * (1.0 - e)
		var col := Color(lk.color, lk.color.a * (1.0 - e * e))
		if th <= 0.3:
			continue
		var pts := _points(c, lk, int(born * 1000.0))
		var n := maxi(int(ceil((pts.size() - 1) * open)), 1)
		for i in mini(n, pts.size() - 1):
			_seg(lk.tex, to_local(pts[i]), to_local(pts[i + 1]), th, col)
	draw_set_transform(Vector2.ZERO)


## 금 꺾임 점들 (같은 갈라짐이면 늘 같은 모양: born 씨앗).
func _points(c: Dictionary, lk: BranchCrackLook, seed_i: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ring := float(c["ring"])
	var a: Vector2 = c["a"]
	if ring > 0.0:
		var k := maxi(lk.bends * 3, 8)
		for i in k + 1:
			var r := ring + (_jit(seed_i, i) * lk.bend_px if i % k != 0 else 0.0)
			pts.append(a + Vector2.from_angle(TAU * i / k) * r)
		return pts
	var b: Vector2 = c["b"]
	var side := (b - a).orthogonal().normalized()
	for i in lk.bends + 1:
		var t := float(i) / lk.bends
		var off := _jit(seed_i, i) * lk.bend_px if i > 0 and i < lk.bends else 0.0
		pts.append(a.lerp(b, t) + side * off)
	return pts


static func _jit(seed_i: int, i: int) -> float:
	return float(((seed_i * 73856093) ^ (i * 19349663)) % 2001) / 1000.0 - 1.0


func _seg(tex: Texture2D, p: Vector2, q: Vector2, th: float, col: Color) -> void:
	var d := q - p
	draw_set_transform((p + q) * 0.5, d.angle())
	draw_texture_rect(tex, Rect2(Vector2(-d.length() * 0.55, -th * 0.5), Vector2(d.length() * 1.1, th)), false, col)
