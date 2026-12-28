class_name SetPieceGait
extends RefCounted
## 나간 거리로 걸음 칸을 넘기고 디딘 발을 땅에 박는 셈 (35, SetPieceGaitData). 순수 계산이라 시험이 직접 읽는다.
## 쓰는 법: at(간 거리 / stride + 제 어긋남, 시트 줄, 가는 쪽) → cell·grounded·slip·under·lift·steps. px는 크기 1일 때 값이라 부르는 쪽이 제 크기를 곱한다.
## 몸은 매끄럽게 나아가고, 디딘 동안에는 그림의 아랫변만 옮겨 (low() → SetPieceCrowd.quad의 low) 발끝이 땅의 한 자리에 남는다.

var g: SetPieceGaitData
var cell := 0  ## 시트의 가로 칸
var grounded := false  ## 디딘 발이 있는가
var slip := Vector2.ZERO  ## 그려진 발끝을 옮길 px (아랫변에는 low()로)
var under := Vector2.ZERO  ## 몸 아래 땅에서 디딘 발까지 (그림자·먼지 자리). 뜨면 다음 디딜 자리로 넘어가는 중
var bob := Vector2.ZERO  ## 몸(그림)을 옮길 px (sway). 땅의 자리(under)는 이것과 상관없다
var toe := Vector2.ZERO  ## 이 칸의 그림 속 발끝 (몸 아래 땅에서 px)
var part := 0.0  ## 이 디딤(뜸)이 지난 몫 (0~1)
var lift := 0.0  ## 뜬 정도 (0 디딤 ~ 1 가장 높이)
var steps := 0  ## 여태 디딘 수 (바뀌면 발이 막 닿은 것)
var _depth := 1.0  ## 발끝의 칸 안 높이
var _starts := PackedFloat32Array()
var _size: Vector2
var _foot: Vector2


func _init(data: SetPieceGaitData, size: Vector2, foot: Vector2) -> void:
	g = data if data else SetPieceGaitData.new()  # 비어 있으면 발을 박지 않고 칸만 넘긴다
	_size = size
	_foot = foot
	var sum := 0.0
	for s in g.shares:
		sum += s
	var at_now := 0.0
	for s in g.shares:
		_starts.append(at_now / sum)
		at_now += s
	_starts.append(1.0)


func at(cycle: float, row: int, dir: Vector2) -> void:
	var f := fposmod(cycle, 1.0)
	var n := g.cells.size()
	var k := 0
	while k < n - 1 and f >= _starts[k + 1]:
		k += 1
	var first := k
	while first > 0 and g.planted[first - 1] == g.planted[k]:
		first -= 1
	var last := k
	while last < n - 1 and g.planted[last + 1] == g.planted[k]:
		last += 1
	cell = g.cells[k]
	grounded = g.planted[k] >= 0
	toe = foot_at(row, k)
	_depth = _feet(row, k).y
	steps = floori(cycle) * n + first
	part = inverse_lerp(_starts[first], _starts[last + 1], f)
	bob = dir * g.sway * (1.0 - 2.0 * part if grounded else -cos(PI * part))
	if grounded:
		lift = 0.0
		under = _planted(row, first, last, 1.0 - 2.0 * part, dir)
		slip = under - toe - bob
		return
	# 뜬 동안: 그림을 늘인 몫만 앞 디딤의 끝에서 다음 디딤의 처음으로 잇는다 (발끝까지 끌어당기면 그림이 크게 기운다)
	lift = sin(PI * part)
	var n := g.cells.size()
	var from := _near(row, first - 1, -1.0, dir)
	var to := _near(row, last + 1, 1.0, dir)
	slip = (from - foot_at(row, posmod(first - 1, n)) + dir * g.sway).lerp(to - foot_at(row, posmod(last + 1, n)) - dir * g.sway, part)
	if dir.x != 0.0:  # 옆으로 달리면 발굽은 땅 줄에, 그림자는 다음 디딜 발로 이어진다
		slip.y = -toe.y
		under = from.lerp(to, part)
	else:
		under = toe + bob + slip


## 칸 k가 든 디딤의 끝(end -1) 또는 처음(+1) 발 자리.
func _near(row: int, k: int, end: float, dir: Vector2) -> Vector2:
	var n := g.cells.size()
	k = posmod(k, n)
	var first := k
	while first > 0 and g.planted[first - 1] == g.planted[k]:
		first -= 1
	var last := k
	while last < n - 1 and g.planted[last + 1] == g.planted[k]:
		last += 1
	return _planted(row, first, last, end, dir)


## first~last 칸의 디딤에서 발 자리 (몸 아래 땅에서 px): 디딘 동안 몸 앞(+1)에서 뒤(-1)로.
func _planted(row: int, first: int, last: int, ahead: float, dir: Vector2) -> Vector2:
	var mean := Vector2.ZERO
	for i in range(first, last + 1):
		mean += foot_at(row, i) / (last - first + 1)
	if dir.x != 0.0:
		mean.y = 0.0  # 옆으로 달리면 발은 늘 땅 줄에
	return mean + dir * ahead * (_starts[last + 1] - _starts[first]) * 0.5 * g.stride


## 발끝이 px만큼 움직이도록 그림(위에서 cut 몫까지만 그림)의 아랫변을 옮길 px: 윗변은 그대로라 발은 아랫변보다 덜 움직인다.
func low(px: Vector2, cut: float = 1.0) -> Vector2:
	return px * cut / _depth


## 시트의 가로 칸 at_cell이 한가운데인 바퀴 안 자리 (0~1): 정한 때에 정한 칸이 오게 어긋남을 맞출 때.
func middle(at_cell: int) -> float:
	var k := g.cells.find(at_cell)
	return (_starts[k] + _starts[k + 1]) * 0.5


## 걸음 차례 k칸의 디딘 발끝 (몸 아래 땅에서 px, 크기 1).
func foot_at(row: int, k: int) -> Vector2:
	return (_feet(row, k) - _foot) * _size


func _feet(row: int, k: int) -> Vector2:
	var i := row * g.cells.size() + k
	return g.feet[i] if i < g.feet.size() else _foot
