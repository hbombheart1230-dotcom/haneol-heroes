class_name SetPieceReds
extends RefCounted
## 역사 장면의 그림이 붉은 예고와 몸(영웅·적장)에 길을 비키는 규칙 한 곳 (33, 네 장면이 같이 쓴다).
## 보통 예고 (적 공격 · 우두머리 표시): 그 자리의 그림만 몸 아래 층으로, 키는 SetPieceSceneData.under_red 몫.
## 우두머리 필살 범위 (PilsalRange): 테가 바닥 가까운 층(z 2)이라, 보이는 동안 장면의 모든 그림이 아래 층으로 내려가고 키도 낮아진다.
## 쓰는 법: 그릴 때마다 look() → tops(part)로 위 그림을 어느 층에 그릴지 → 그림마다 squat(번호, 발, 키) · is_low(번호).
## 층을 그리는 차례(위가 먼저일 수 있다)와 상관없게, 번호마다 한 때(u)에 한 번만 재고 두 층이 같은 답을 쓴다.

const BODY := Vector3(60.0, 240.0, 70.0)  ## 보통 몸: 반폭(그림마다의 clear에 이미 든 몫), 위로 키(대장), 발 아래 px
const STEP := 60.0  ## 큰 그림을 짚는 사이(px)

var show: Node2D
## 필살 범위가 보이는 중.
var big := false
var _reds: Array[Object] = []  # contains(자리)를 가진 것: EnemyAttack · BossMark
var _k: Dictionary = {}  # 번호 → [지금 키 몫, 갈 키 몫, 잰 때]
var _leads: Array[Rect2] = []
var _leads_at := INF
var _turn := 0
var _step := 0.0
var _u := INF


func _init(owner_show: Node2D) -> void:
	show = owner_show


## 새 장면.
func reset() -> void:
	_k.clear()
	_reds.clear()
	_u = INF
	_leads_at = INF
	_turn = 3
	big = false


## 한 때에 한 번만 본다 (층마다 불러도 된다). 필살은 늘, 나머지 예고는 네 번에 한 번 다시 모은다.
func look() -> void:
	var u: float = show.u
	if u == _u:
		return
	_step = clampf(u - _u, 0.0, 0.1) / 0.1 if _u != INF else 0.0
	_u = u
	_turn = (_turn + 1) % 4
	big = false
	if u == INF or show.ev.host == null:
		return
	if _turn == 0:
		_reds.clear()
	var homes: Array[Node] = []
	for e in show.ev.host.enemies():
		var en := e as Enemy
		if en == null or not is_instance_valid(en):
			continue
		if PilsalRange.active(en) and PilsalRange.shown(en):
			big = true
		if _turn != 0:
			continue
		if FireView.tells(en):
			_reds.append(en.attack)
		if not homes.has(en.get_parent()):  # 중장도 표시를 놓는다
			homes.append(en.get_parent())
	for h in homes:
		for c in h.get_children():
			var m := c as BossMark
			if m and m.data and not m.is_queued_for_deletion() and m.shown_warning():
				_reds.append(m)


## 위 층 그림을 이번 층에 그리나: 보통은 위(FIRE), 필살 예고 동안은 아래(HULL).
func tops(part: int) -> bool:
	return part == AllyShow.Part.ALL or (part == AllyShow.Part.HULL) == big


## 그림 하나의 키 몫 (1 → under_red로 스르르). 한 때에 여러 번 불러도 같다. 자리는 넷에 하나씩 돌아가며 본다.
func squat(key: int, at: Vector2, tall: float) -> float:
	if not _k.has(key):
		var from := _goal(at, tall)  # 처음 나타날 때는 바로
		_k[key] = [from, from, _u]
	var k: Array = _k[key]
	if k[2] == _u:
		return k[0]
	k[2] = _u
	if posmod(key, 4) == _turn:
		k[1] = _goal(at, tall)
	k[0] = move_toward(k[0], k[1], _step)
	return k[0]


## 마지막으로 잰 키 몫 (squat 뒤에).
func now(key: int) -> float:
	return _k[key][0] if _k.has(key) else 1.0


## 예고에 걸쳐 아래 층으로 가야 하나.
func is_low(key: int) -> bool:
	return big or (_k.has(key) and _k[key][1] < 1.0)


func _goal(at: Vector2, tall: float) -> float:
	return show.data.scene.under_red if big or on_red(at, tall) else 1.0


## 큰 그림의 칸 box에 붉은 예고가 걸치나 (STEP 간격으로 촘촘히 짚는다).
func box_on_red(box: Rect2) -> bool:
	if _reds.is_empty() or not box.has_area():
		return false
	for x in ceili(box.size.x / STEP) + 1:
		for y in ceili(box.size.y / (STEP * 1.5)) + 1:
			if on_red(Vector2(minf(box.position.x + x * STEP, box.end.x), minf(box.position.y + (y + 1) * STEP * 1.5, box.end.y)), STEP):
				return true
	return false


## 발이 at인 키 tall의 그림이 붉은 예고에 걸치는가 (발·가운데·끝).
func on_red(at: Vector2, tall: float) -> bool:
	for i in _reds.size():
		var a: Variant = _reds[i]  # 표시는 그새 사라졌을 수 있다
		if is_instance_valid(a) and (a.contains(at) or a.contains(at - Vector2(0, tall * 0.5)) or a.contains(at - Vector2(0, tall))):
			return true
	return false


## 그림이 덮으면 안 되는 몸 (영웅 + 정예·중장·우두머리): 보통 몸보다 넓은 만큼의 폭, 발 아래에서 머리까지. 거인은 제 그림 크기로.
func leads() -> Array[Rect2]:
	if _leads_at == show.u:  # 한 때에 한 번만 모은다 (층마다 부른다)
		return _leads
	_leads_at = show.u
	_leads = []
	if show.ev.host and show.ev.host.player:
		_leads.append(body(show.ev.host.player.global_position, 0.0))
	for n in show.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e.data and (e.data.is_boss or CommanderBrain.is_commander(e)) and e.health and e.health.is_alive():
			_leads.append(body_of(e))
	return _leads


## 적장·우두머리의 몸 자리 (거인은 제 그림 크기로).
static func body_of(e: Enemy) -> Rect2:
	var giant := GiantFrame.is_giant(e, GiantFrameData.get_default())
	return body(e.global_position, e.data.look_size * (PilsalPushPlan.FORM_GROW if GiantForm.on(e) else 1.0) if giant else 0.0)


## 발이 at인 몸의 자리. px = 거인 그림 크기 (0 = 보통 몸).
static func body(at: Vector2, px: float) -> Rect2:
	var wide := maxf(px * PilsalPushPlan.GIANT_BOX.x - BODY.x, 0.0)
	var tall := maxf(px * PilsalPushPlan.GIANT_BOX.y, BODY.y)
	return Rect2(at.x - wide, at.y - tall, wide * 2.0, tall + BODY.z)


## 발이 at에 닿고 키가 tall인 그림이 그 몸을 가리는가 (옆으로 clear까지).
static func near_lead(at: Vector2, bodies: Array[Rect2], clear: float, tall: float = 0.0) -> bool:
	for b in bodies:
		if at.x > b.position.x - clear and at.x < b.end.x + clear and at.y > b.position.y and at.y < b.end.y + tall:
			return true
	return false
