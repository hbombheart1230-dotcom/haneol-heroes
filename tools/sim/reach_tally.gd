class_name ReachTally
extends RefCounted
## 영웅이 친 적이 화면 안이었나 (자동 조작 전용, 읽기만 — 세종 '먼 데서 안전하게 깎기' 재기, 메인 12-16).
##   HH_AP_REACH=1 이면 판마다 [vs-reach] 한 줄 (JSON): 적이 피해를 받은 횟수·피해 합, 그중 화면(CameraView.settled_rect: 따라가기 다 된 화면) 밖,
##   화면 밖이면 얼마나 밖 (<60·60~150·150+), 영웅과의 거리 칸 (<300·300~450·450~600·600+), 보이는 반폭·반높이.

var on := OS.get_environment("HH_AP_REACH") == "1"
var r := {"hits": 0, "dmg": 0, "off_hits": 0, "off_dmg": 0, "o60": 0, "o150": 0, "ofar": 0, "d300": 0, "d450": 0, "d600": 0, "dfar": 0, "half": ""}
var _tree: SceneTree
var _player: Node2D


static func begin(tree: SceneTree, player: Node2D) -> ReachTally:
	var t := ReachTally.new()
	if t.on:
		t._start(tree, player)
	return t


func _start(tree: SceneTree, player: Node2D) -> void:
	_tree = tree
	_player = player
	for e in tree.get_nodes_in_group(Enemy.GROUP):
		_hook(e)
	if not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)


func stop() -> void:
	if _tree and _tree.node_added.is_connected(_on_added):
		_tree.node_added.disconnect(_on_added)


func _on_added(n: Node) -> void:
	if n is Enemy:
		n.ready.connect(_hook.bind(n), CONNECT_ONE_SHOT)


func _hook(e: Node) -> void:
	var h := e.get_node_or_null("Health")
	if h and not h.damaged.is_connected(_on_damaged):
		h.damaged.connect(_on_damaged.bind(e))


func _on_damaged(_ent: Node, _t: int, _amount: int, _inc: int, _mult: float, applied: int, e: Node) -> void:
	if applied <= 0 or not is_instance_valid(e) or not is_instance_valid(_player) or not e.is_inside_tree():
		return
	var vp := (e as Node).get_viewport()
	var view := CameraView.settled_rect(vp)
	if view.size == Vector2.ZERO:
		return
	if r["half"] == "":
		r["half"] = "%dx%d" % [roundi(view.size.x * 0.5), roundi(view.size.y * 0.5)]
	var pos := (e as Node2D).global_position
	var d := pos.distance_to(_player.global_position)
	r["hits"] += 1
	r["dmg"] += applied
	if not view.has_point(pos):
		r["off_hits"] += 1
		r["off_dmg"] += applied
		var out := maxf(maxf(view.position.x - pos.x, pos.x - view.end.x), maxf(view.position.y - pos.y, pos.y - view.end.y))
		r["o60" if out < 60.0 else ("o150" if out < 150.0 else "ofar")] += 1  # 화면 밖으로 얼마나 (번짐 130 안팎)
	r["d300" if d < 300.0 else ("d450" if d < 450.0 else ("d600" if d < 600.0 else "dfar"))] += 1


func finish(label: String, miss: float, s: int) -> void:
	stop()
	if on:
		print("[vs-reach] %s miss %d seed %d %s" % [label, roundi(miss * 100.0), s, JSON.stringify(r)])
