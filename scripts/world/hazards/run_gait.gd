class_name RunGait
extends RefCounted
## 땅에 붙은 달리기 (35, RunGaitData): 칸을 시간이 아니라 실제 나간 거리로 넘기고, 닿은 발은 닿은 땅에 박아 둔다.
## 쓰는 법: 군사마다 하나. 틀마다 run(발 자리)나 stand(발 자리) → cell · lean(다리를 비스듬히 펼 양) · up · air를 읽어 그린다.

enum Step { CONTACT, DOWN, PUSH, FLIGHT }
const PUFFS := 4
const FLY := -1
const START := -2

var d: RunGaitData
var side := 1.0
var scale := 1.0
var cell := 1  ## 여덟 자세 가운데 (0~7)
var lean := Vector2.ZERO  ## 닿은 발이 그림의 발 자리에서 옮겨질 양 (화면 px)
var up := 0.0  ## 몸이 떠오른 높이 (px)
var air := 0.0  ## 0 = 땅에 닿음, 1 = 가장 높이 뜸 (그림자가 작고 옅어진다)
var foot := Vector2.ZERO  ## 닿은 발 (뜬 동안엔 지난 발에서 다음 발로): 그림자 자리
var puffs: Array[Vector4] = []  ## 흙먼지: (x, y, 나온 때, 크기)
var _at := Vector2.INF
var _s := 0.0  ## 한 바퀴 안에서 나간 거리 (크기 1 px)
var _plant := Vector2.ZERO
var _leg := START  ## 딛고 있는 걸음 (0·1), 뜨면 FLY, 서 있다가 나서면 START


func _init(data: RunGaitData, side_: float, scale_: float) -> void:
	d = data
	side = side_
	scale = scale_
	_s = _edge(1)  # 출발은 눌린 몸에서 차고 오른다


## 지금 자세가 시트 줄에서 몇 째 칸인가.
func column() -> int:
	return d.first + cell if cell < 4 else d.second + cell - 4


## 한 걸음(발 하나)에 나가는 거리. 한 바퀴는 두 걸음.
func step_length() -> float:
	return d.lead + d.toes.x - d.toes.z + d.push + d.flight


## 그림 c(0~2)의 발끝이 땅에 박힌 발과 딱 맞는 때의 거리.
func _mark(c: int) -> float:
	return d.lead + d.toes.x - d.toes[c]


## 칸 c가 끝나는 거리.
func _edge(c: int) -> float:
	match c:
		0:
			return (_mark(0) + _mark(1)) * 0.5
		1:
			return (_mark(1) + _mark(2)) * 0.5
		2:
			return _mark(2) + d.push
	return step_length()


## 서 있던 군사가 at에서 달리기 시작한다: 눌린 몸에서 차고 오름으로.
func start(at: Vector2, u: float) -> void:
	_at = at
	_s = _edge(1)
	_leg = START
	puff(at + Vector2(-side * 20.0 * scale, 0.0), u, 1.4)


## 옆모습이 갈 수 있는 자리: 위아래로는 옆으로 간 만큼의 slope까지만 (넘으면 비스듬한 길로 늦게 따라간다).
func path(want: Vector2) -> Vector2:
	if _at == Vector2.INF:
		return want
	return Vector2(want.x, move_toward(_at.y, want.y, absf(want.x - _at.x) * d.slope))


## 달린다: at = 이 틀의 몸 자리. 나간 거리만큼 칸이 넘어간다.
func run(at: Vector2, u: float) -> void:
	if _at == Vector2.INF:
		start(at, u)
	var go := at - _at
	_at = at
	_s = fposmod(_s + go.length() * signf(go.x * side) / scale, step_length() * 2.0)
	var leg := 0 if _s < step_length() else 1
	var s := _s - leg * step_length()
	var c := 0
	while c < 3 and s >= _edge(c):
		c += 1
	cell = leg * 4 + c
	if c == Step.FLIGHT:
		var p := (s - _edge(2)) / d.flight
		air = sin(PI * p)
		up = d.lift * scale * air
		lean = Vector2.ZERO
		var ahead := d.toes.x + d.lead + (1.0 - p) * d.flight  # 다음에 디딜 자리: 그림자는 지난 발에서 그리로 이어서 간다
		foot = (_plant if _leg != START else at).lerp(at + Vector2(side * ahead * scale, 0.0), p)
		if _leg >= 0:
			_leg = FLY
		return
	var toe := at + Vector2(side * d.toes[c] * scale, 0.0)
	if _leg != leg:
		var fresh := _leg != leg and _leg != START
		_leg = leg
		var way := go.normalized() * signf(go.x * side) if not is_zero_approx(go.x) else Vector2(side, 0.0)
		_plant = toe + Vector2(way.x * (_mark(c) - s), way.y * (_edge(2) * 0.5 - s)) * scale  # 비스듬한 길: 딛는 동안 오르내릴 높이의 가운데에 디뎌 다리가 위아래로 고르게 펴진다
		if fresh:
			puff(_plant + Vector2(-side * 16.0 * scale, 0.0), u, 1.0)
	else:  # 길이 갑자기 꺾여 다리가 다 펴지면 넘친 만큼만 끌린다
		_plant = toe + (_plant - toe).limit_length(d.reach * scale)
	air = 0.0
	up = 0.0
	lean = _plant - toe
	foot = _plant


## 서서 하는 동작 (벰·숨 고름): 칸은 장면이 고른다.
func stand(at: Vector2) -> void:
	_at = at
	_leg = START
	lean = Vector2.ZERO
	up = 0.0
	air = 0.0
	foot = at


func puff(at: Vector2, u: float, size: float) -> void:
	puffs.append(Vector4(at.x, at.y, u, size * scale))
	if puffs.size() > PUFFS:
		puffs.pop_front()
