class_name BehindTell
extends Control
## 등 뒤 예고 알림 (사용자 12-07 결정 '금빛 붓 쉼표', 값은 BehindTellData): 영웅이 보는 쪽(화면에 그려진 쪽) 기준 뒤 반원에서
## 적이 예고를 시작하면 그 순간 life초 동안 영웅 곁에서 그쪽으로 뻗는 짧은 금 붓 획 하나 (한 번에 max_shown개까지).
## 예고 색(인주)이 아닌 금 + 먹 그림자. 그림만 — 판정·시간은 그대로. 끄면 적을 훑지도 다시 그리지도 않는다.
## 새 예고는 EnemyAttack.windup_serial로 가린다 (느린 프레임 하나에 같은 적이 예고를 두 번 시작해도 놓치지 않게).
## 우두머리 쫓아 내닫기(BossChaseDash) 예고도 같은 방식으로 (메인 12-07: 우두머리가 등 뒤에서 오는 것이 가장 아픔).

const PATH := "res://data/feel/behind_tell.tres"

var player: Node2D
var data: BehindTellData
var shown: Array = []  # [{dir: Vector2, age: float}]
var _seen := {}  # 적 → 마지막으로 본 예고 번호 Vector2i(공격, 쫓아 내닫기)
var _last_started := -1  # 지난 훑기 때 모든 적 예고 시작 합계 (그대로면 훑지 않는다)
var _was_on := false


## 싸움 위·HUD 아래: HudView의 자식이면 단추·배지 위에 그려지므로, HUD 층에서 HudView 바로 앞(먼저 그림)에 둔다.
static func attach(hud: Control, p: Node2D) -> BehindTell:
	var c := BehindTell.new()
	c.name = "BehindTell"
	c.player = p
	c.data = load(PATH) as BehindTellData if ResourceLoader.exists(PATH) else BehindTellData.new()
	var layer := hud.get_parent()
	if layer == null:
		hud.add_child(c)
		return c
	layer.add_child(c)
	layer.move_child(c, hud.get_index())
	return c


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if data == null or not data.on or get_tree().paused:
		if data == null or not data.on:
			_was_on = false
			if not shown.is_empty():
				shown.clear()
				queue_redraw()
		return
	if not _was_on:  # 켜는 순간: 지금 예고 중인 것은 새 것으로 세지 않는다 (번호만 적어 둠)
		_was_on = true
		_prime()
	var had := not shown.is_empty()
	for i in range(shown.size() - 1, -1, -1):  # 제자리에서 지움 (매 프레임 새 배열을 만들지 않게)
		shown[i]["age"] = float(shown[i]["age"]) + delta
		if float(shown[i]["age"]) >= data.life:
			shown.remove_at(i)
	scan()
	if had or not shown.is_empty():
		queue_redraw()


## 지금 번호를 적어 둔다 (알리지 않음).
func _prime() -> void:
	_seen.clear()
	for o in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e and is_instance_valid(e) and e.attack:
			_seen[e] = serials(e)
	_last_started = EnemyAttack.windups_started


## 지난 훑기 뒤 새로 예고를 시작한 적 가운데 등 뒤인 것을 더한다. 아무 적도 예고를 시작하지 않았으면 훑지 않는다.
func scan() -> void:
	if EnemyAttack.windups_started == _last_started:
		return
	_last_started = EnemyAttack.windups_started
	var p := MetaRef.valid(player) as Player
	if p == null or not is_inside_tree():
		return
	var look := _shown_look(p)  # 화면에 그려진 몸이 보는 쪽 — 사용자가 보는 '등 뒤'
	var face := look.normalized() if look.length_squared() > 0.01 else Vector2.DOWN
	var alive := {}
	for o in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.attack == null:
			continue
		var now := serials(e)
		alive[e] = true
		var was: Vector2i = _seen.get(e, Vector2i.ZERO)
		if was == now:
			continue
		_seen[e] = now
		var cd := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
		var fresh := (now.x != was.x and e.attack.state == EnemyAttack.State.WINDUP) \
			or (now.y != was.y and cd != null and cd.state == BossChaseDash.State.WINDUP)
		if not fresh:  # 이미 예고를 마친 것 (아주 느린 프레임) — 알릴 때가 지났다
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


## 적의 예고 번호 (공격, 쫓아 내닫기 — 없으면 0).
static func serials(e: Enemy) -> Vector2i:
	var cd := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
	return Vector2i(e.attack.windup_serial if e.attack else 0, cd.windup_serial if cd else 0)


## 그려진 몸 방향 (PlayerView가 돌리는 중·기술 몸짓 포함), 없으면 FaceTarget 기준.
static func _shown_look(p: Player) -> Vector2:
	var v := p.get_node_or_null("PlayerView") as PlayerView
	if v and v.shown_facing().length_squared() > 0.0001:
		return v.shown_facing()
	return FaceTarget.shown_dir(p)


func _draw() -> void:
	if shown.is_empty() or not is_instance_valid(player):
		return
	var hero := get_viewport().get_canvas_transform() * player.global_position - Vector2(0, data.body_up)
	for s in shown:
		var d: Vector2 = s["dir"]
		var t := clampf(float(s["age"]) / maxf(data.life, 0.01), 0.0, 1.0)
		var fade := 1.0 - t * t
		var a0 := hero + d * data.radius
		# 처음 1/3 동안 뻗는다. 먹 그림자(조금 아래·오른쪽) 위에 금 획.
		var b := a0 + d * (data.length_start + data.length_grow * minf(t * 3.0, 1.0))
		InkPaint.along(self, InkPaint.STROKE, a0 + Vector2(3, 3), b + Vector2(3, 3), data.thick * 1.2, Color(data.shadow, data.shadow.a * fade))
		InkPaint.along(self, InkPaint.STROKE, a0, b, data.thick, Color(data.gold, data.gold.a * fade))
