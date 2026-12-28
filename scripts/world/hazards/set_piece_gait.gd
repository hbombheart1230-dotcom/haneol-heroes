class_name SetPieceGait
extends RefCounted
## 나간 거리로 걸음 칸을 넘기고 디딘 발을 땅에 박는 셈 (35, SetPieceGaitData). 순수 계산이라 시험이 직접 읽는다.
## 쓰는 법: at(간 거리 / stride + 제 어긋남, 시트 줄, 가는 쪽) → cell·grounded·slip·under·lift·steps. px는 크기 1일 때 값이라 부르는 쪽이 제 크기를 곱한다.
## 몸은 매끄럽게 나아가고, 디딘 동안에는 그림의 아랫변만 옮겨 (low() → SetPieceCrowd.quad의 low) 발끝이 땅의 한 자리에 남는다.

var g: SetPieceGaitData
var cell := 0  ## 시트의 가로 칸
var grounded := false  ## 디딘 발이 있는가
var slip := Vector2.ZERO  ## 그려진 발끝을 옮길 px (아랫변에는 low()로)
var under := Vector2.ZERO  ## 몸 아래 땅에서 디딘 발까지 (그림자·먼지 자리). 뜨면 0
var bob := Vector2.ZERO  ## 몸(그림)을 옮길 px (sway). 땅의 자리(under)는 이것과 상관없다
var toe := Vector2.ZERO  ## 이 칸의 발끝 (몸 아래 땅에서 px): 뜬 칸의 그림자는 이 밑에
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
	var part := inverse_lerp(_starts[first], _starts[last + 1], f)
	bob = dir * g.sway * (1.0 - 2.0 * part if grounded else -cos(PI * part))
	if not grounded:
		slip = Vector2.ZERO
		under = Vector2.ZERO
		lift = sin(PI * part)
		return
	lift = 0.0
	var middle := (_starts[first] + _starts[last + 1]) * 0.5
	var mean := Vector2.ZERO
	for i in range(first, last + 1):
		mean += foot_at(row, i) / (last - first + 1)
	if dir.x != 0.0:
		mean.y = 0.0  # 옆으로 달리면 발은 늘 땅 줄에
	under = mean - dir * (f - middle) * g.stride
	slip = under - toe - bob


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
