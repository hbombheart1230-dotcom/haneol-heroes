class_name BehindTell
extends Control
## 등 뒤 예고 알림 (사용자 12-07 시험, 값은 BehindTellData): 영웅이 보는 쪽 기준 뒤 반원에서 적이 예고를 시작하면
## 그 순간 life초 동안 영웅 곁에 그쪽으로 짧은 붓 표시 하나 (한 번에 max_shown개까지). 예고 색(인주)이 아닌 먹·금.
## 그림만 — 판정·시간은 그대로. 끄면(style 0) 적을 훑지도 다시 그리지도 않는다.

const PATH := "res://data/feel/behind_tell.tres"

var player: Node2D
var data: BehindTellData
var shown: Array = []  # [{dir: Vector2, age: float}]
var _seen := {}  # 적 → 이번 예고를 이미 봤다 (예고가 끝나면 지운다)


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
	if data == null or data.style <= 0:
		_seen.clear()  # 다시 켤 때 지난 예고를 새 것으로 세거나 놓치지 않게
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


## 이번 프레임 새로 예고를 시작한 적 가운데 등 뒤인 것을 더한다.
func scan() -> void:
	var p := MetaRef.valid(player) as Player
	if p == null or not is_inside_tree():
		return
	var look := FaceTarget.shown_dir(p)  # 화면에 그려진 보는 쪽 (치는 동안은 친 적 쪽) — 사용자가 보는 '등 뒤'
	var face := look.normalized() if look.length_squared() > 0.01 else Vector2.DOWN
	var alive := {}
	for o in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
			continue
		alive[e] = true
		if _seen.has(e):
			continue
		_seen[e] = true
		var to := e.global_position - p.global_position
		if to.length() > data.reach or to.length_squared() < 1.0:
			continue
		if face.dot(to.normalized()) >= data.back_dot:
			continue
		shown.append({"dir": to.normalized(), "age": 0.0})
		while shown.size() > data.max_shown:
			shown.pop_front()
	if _seen.size() != alive.size():  # 예고가 끝난 적은 다음 예고를 다시 본다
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
		match data.style:
			1:  # 먹 물결: 영웅 둘레 그쪽으로 붓 호, 바깥으로 번지며 사라짐 + 안쪽 금 실선
				var r := data.radius + 18.0 * t
				var a := d.angle()
				InkPaint.arc(self, hero, r, a - 0.65, a + 0.65, 18.0, Color(data.ink, data.ink.a * fade), 10)
				InkPaint.arc(self, hero, r - 10.0, a - 0.5, a + 0.5, 7.0, Color(data.gold, data.gold.a * fade), 8)
			2:  # 금빛 붓 쉼표: 영웅에서 그쪽으로 뻗는 짧은 금 획 (먹 그림자 밑)
				var a0 := hero + d * (data.radius - 8.0)
				var b := a0 + d * (36.0 + 46.0 * minf(t * 3.0, 1.0))
				InkPaint.along(self, InkPaint.STROKE, a0 + Vector2(3, 3), b + Vector2(3, 3), 24.0, Color(data.ink, 0.7 * fade))
				InkPaint.along(self, InkPaint.STROKE, a0, b, 20.0, Color(data.gold, fade))
			3:  # 발밑 먹 번짐: 그쪽 발치에 먹 튐 + 금 방울 하나
				var feet := hero + Vector2(0, data.body_up) + d * (data.radius * 0.7)
				var sz := Vector2(84, 58) * (0.75 + 0.35 * t)
				InkPaint.stamp(self, InkPaint.SPLAT, feet, d.angle(), sz, Color(data.ink, data.ink.a * fade))
				InkPaint.stamp(self, InkPaint.DOT, feet + d * 26.0, 0.0, Vector2(18, 18), Color(data.gold, fade))
