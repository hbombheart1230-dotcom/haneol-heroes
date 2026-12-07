class_name BehindTell
extends Control
## 등 뒤 예고 알림 (사용자 12-07 결정 '금빛 붓 쉼표', 값은 BehindTellData): 영웅이 보는 쪽(화면에 그려진 쪽) 기준 뒤 반원에서
## 적이 예고를 시작하면 그 순간 life초 동안 영웅 곁에서 그쪽으로 뻗는 짧은 금 붓 획 하나 (한 번에 max_shown개까지).
## 예고 색(인주)이 아닌 금 + 먹 그림자. 그림만 — 판정·시간은 그대로. 끄면 적을 훑지도 다시 그리지도 않는다.
## 새 예고는 EnemyAttack.windup_serial로 가린다 (느린 프레임 하나에 같은 적이 예고를 두 번 시작해도 놓치지 않게).

const PATH := "res://data/feel/behind_tell.tres"

var player: Node2D
var data: BehindTellData
var shown: Array = []  # [{dir: Vector2, age: float}]
var _seen := {}  # 적 → 마지막으로 본 예고 번호


static func attach(hud: Control, p: Node2D) -> BehindTell:
	var c := BehindTell.new()
	c.name = "BehindTell"
	c.player = p
	c.data = load(PATH) as BehindTellData if ResourceLoader.exists(PATH) else BehindTellData.new()
	hud.add_child(c)
	return c


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if data == null or not data.on:
		_seen.clear()  # 다시 켤 때 지난 예고를 새 것으로 세지 않게
		if not shown.is_empty():
			shown.clear()
			queue_redraw()
		return
	var had := not shown.is_empty()
	for i in range(shown.size() - 1, -1, -1):  # 제자리에서 지움 (매 프레임 새 배열을 만들지 않게)
		shown[i]["age"] = float(shown[i]["age"]) + delta
		if float(shown[i]["age"]) >= data.life:
			shown.remove_at(i)
	scan()
	if had or not shown.is_empty():
		queue_redraw()


## 지난 훑기 뒤 새로 예고를 시작한 적 가운데 등 뒤인 것을 더한다.
func scan() -> void:
	var p := MetaRef.valid(player) as Player
	if p == null or not is_inside_tree():
		return
	var look := FaceTarget.shown_dir(p)  # 화면에 그려진 보는 쪽 (치는 동안은 친 적 쪽) — 사용자가 보는 '등 뒤'
	var face := look.normalized() if look.length_squared() > 0.01 else Vector2.DOWN
	var alive := {}
	for o in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.attack == null:
			continue
		var serial := e.attack.windup_serial
		alive[e] = true
		if int(_seen.get(e, 0)) == serial:
			continue
		_seen[e] = serial
		if e.attack.state != EnemyAttack.State.WINDUP:  # 이미 예고를 마친 것 (아주 느린 프레임) — 알릴 때가 지났다
			continue
		var to := e.global_position - p.global_position
		if to.length() > data.reach or to.length_squared() < 1.0:
			continue
		if face.dot(to.normalized()) >= data.back_dot:
			continue
		shown.append({"dir": to.normalized(), "age": 0.0})
		while shown.size() > data.max_shown:
			shown.pop_front()
	if _seen.size() != alive.size():  # 사라진 적 지우기
		for e in _seen.keys():
			if not alive.has(e):
				_seen.erase(e)


func _draw() -> void:
	if shown.is_empty() or not is_instance_valid(player):
		return
	var hero := get_viewport().get_canvas_transform() * player.global_position - Vector2(0, data.body_up)
	for s in shown:
		var d: Vector2 = s["dir"]
		var t := clampf(float(s["age"]) / maxf(data.life, 0.01), 0.0, 1.0)
		var fade := 1.0 - t * t
		var a0 := hero + d * data.radius
		var b := a0 + d * (data.length_start + data.length_grow * minf(t * 3.0, 1.0))  # 처음 1/3 동안 뻗는다
		InkPaint.along(self, InkPaint.STROKE, a0 + Vector2(3, 3), b + Vector2(3, 3), data.thick * 1.2, Color(data.shadow, data.shadow.a * fade))
		InkPaint.along(self, InkPaint.STROKE, a0, b, data.thick, Color(data.gold, data.gold.a * fade))
