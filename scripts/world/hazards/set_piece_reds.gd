class_name SetPieceReds
extends RefCounted
## 역사 장면의 그림이 붉은 예고에 길을 비키는 규칙 한 곳 (33, 네 장면이 같이 쓴다).
## 보통 예고 (적 공격 · 우두머리 표시): 그 자리의 그림만 몸 아래 층으로, 키는 SetPieceSceneData.under_red 몫.
## 우두머리 필살 범위 (PilsalRange): 테가 바닥 가까운 층(z 2)이라, 보이는 동안 장면의 모든 그림이 아래 층으로 내려가고 키도 낮아진다.
## 쓰는 법: 그릴 때마다 look() → tops(part)로 위 그림을 어느 층에 그릴지 → 그림마다 squat(번호, 발, 키) · is_low(번호).

var show: Node2D
## 필살 범위가 보이는 중.
var big := false
var _reds: Array[Object] = []  # contains(자리)를 가진 것: EnemyAttack · BossMark
var _k: Dictionary = {}  # 번호 → [지금 키 몫, 갈 키 몫]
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
		if en.attack and en.attack.state == EnemyAttack.State.WINDUP and not en.attack.is_shoot():
			_reds.append(en.attack)
		if en.data and en.data.is_boss and not homes.has(en.get_parent()):
			homes.append(en.get_parent())
	for h in homes:
		for c in h.get_children():
			var m := c as BossMark
			if m and m.data and not m.is_queued_for_deletion() and m.shown_warning():
				_reds.append(m)


## 위 층 그림을 이번 층에 그리나: 보통은 위(FIRE), 필살 예고 동안은 아래(HULL).
func tops(part: int) -> bool:
	return part == AllyShow.Part.ALL or (part == AllyShow.Part.HULL) == big


## 그림 하나의 키 몫 (1 → under_red로 스르르). 한 때에 한 번만 부른다. 자리는 넷에 하나씩 돌아가며 본다.
func squat(key: int, at: Vector2, tall: float) -> float:
	if not _k.has(key):
		var from := _goal(at, tall)  # 처음 나타날 때는 바로
		_k[key] = [from, from]
	var k: Array = _k[key]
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


## 발이 at인 키 tall의 그림이 붉은 예고에 걸치는가 (발·가운데·끝).
func on_red(at: Vector2, tall: float) -> bool:
	for i in _reds.size():
		var a: Variant = _reds[i]  # 표시는 그새 사라졌을 수 있다
		if is_instance_valid(a) and (a.contains(at) or a.contains(at - Vector2(0, tall * 0.5)) or a.contains(at - Vector2(0, tall))):
			return true
	return false
