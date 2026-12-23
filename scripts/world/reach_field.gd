class_name ReachField
extends RefCounted
## 영웅이 닿는 곳 (2026-12-04 한산 짐 상자 너머 총수, 사용자 폰 14.1): 적은 몸이 작아 막는 원과 원·벽 사이 주머니에
## 들어가지만 영웅은 못 들어간다. 그 자리에 선 사수는 영웅이 못 닿는 데서 계속 쏘고, 물결도 안 끝난다.
## 칸(CELL px)마다: 걸을 곳 안이고 모든 원에서 (반지름 + 영웅 몸 반지름) 밖이면 영웅 가운데가 설 수 있다.
## 그중 가장 큰 이어진 덩어리 = 영웅이 다니는 곳. 거기서 몸 반지름 + 한 칸 안 = 닿는 곳. 그 밖이 주머니.
## 엔진 AStarGrid2D는 두 점 사이 길만 주고 이어진 덩어리를 안 줘서, 칸 훑기(BFS)를 짧게 직접 한다. 난수를 쓰지 않는다.

const CELL := 16.0
## 칸이 이보다 많으면 칸을 두 배로 (큰 지도 '끝없는 싸움' 4800², 12-22): 지금 전장(약 2만 칸)은 그대로 16px.
## S20 출시 엔진 한 장 120~200ms(지금 전장) — 16px 그대로면 4800²는 약 9만 칸이라 몇 배 걸린다 (일꾼 스레드라 멈칫은 아님).
const MAX_CELLS := 40000

var _origin := Vector2.ZERO
var _w: int = 0
var _h: int = 0
var _main := PackedByteArray()  # 1 = 영웅 가운데가 설 수 있는 가장 큰 덩어리
var _reach := PackedByteArray()  # 1 = 닿는 곳 (덩어리 + 몸 반지름)
## 원 하나가 빠졌을 때 고쳐 쓰는 데 (ReachFieldEdit.without): 원을 지운 뒤 빈 칸, 만든 재료.
var _free := PackedByteArray()
var _circles := PackedVector3Array()
var _poly := PackedVector2Array()
var _hero_r: float = 0.0
var _px: float = CELL  ## 이 지도의 칸 크기 (cell_px)


## circles = 막는 원 (x, y, 반지름), poly = 걸을 곳 (비면 rect), hero_r = 영웅 몸 반지름.
static func build(circles: PackedVector3Array, poly: PackedVector2Array, rect: Rect2, hero_r: float) -> ReachField:
	var f := ReachField.new()
	var box := rect
	if poly.size() >= 3:
		box = Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			box = box.expand(v)
	if not box.has_area():
		return f
	f._origin = box.position
	f._px = cell_px(box)
	f._w = int(ceil(box.size.x / f._px)) + 1
	f._h = int(ceil(box.size.y / f._px)) + 1
	var free := PackedByteArray()
	free.resize(f._w * f._h)
	for j in f._h:
		for i in f._w:
			free[j * f._w + i] = 1 if WalkArea.contains(poly, f._center(i, j)) else 0
	for c in circles:  # 원 둘레 칸만 지운다 (모든 칸 × 모든 원보다 싸다)
		var r := c.z + hero_r
		var lo := f._cell(Vector2(c.x - r, c.y - r))
		var hi := f._cell(Vector2(c.x + r, c.y + r))
		for j in range(maxi(lo.y, 0), mini(hi.y, f._h - 1) + 1):
			for i in range(maxi(lo.x, 0), mini(hi.x, f._w - 1) + 1):
				if f._center(i, j).distance_to(Vector2(c.x, c.y)) < r:
					free[j * f._w + i] = 0
	f._main = _largest(free, f._w, f._h)
	f._reach = _grow(f._main, f._w, f._h, grow_steps(hero_r, f._px))
	f._free = free
	f._circles = circles.duplicate()
	f._poly = poly.duplicate()
	f._hero_r = hero_r
	return f


## 덩어리를 넓히는 칸 수 (몸 반지름 + 한 칸).
static func grow_steps(hero_r: float, px: float = CELL) -> int:
	return int(ceil(hero_r / px)) + 1


## 상자 크기에 맞는 칸 크기: MAX_CELLS 안이면 CELL, 넘으면 두 배씩.
static func cell_px(box: Rect2) -> float:
	var px := CELL
	while (box.size.x / px + 1.0) * (box.size.y / px + 1.0) > MAX_CELLS:
		px *= 2.0
	return px


## p가 주머니 안인지 (걸을 곳 안인데 영웅이 닿지 못하는 곳). 칸이 없으면 false.
func in_pocket(p: Vector2) -> bool:
	var at := _cell(p)
	if _reach.is_empty() or at.x < 0 or at.y < 0 or at.x >= _w or at.y >= _h:
		return false
	return _reach[at.y * _w + at.x] == 0


## p에서 가장 가까운 '영웅이 다니는 곳' 칸 가운데 (주머니가 아니면 p 그대로). 가까운 고리부터, 다 없으면 p.
func out_of_pocket(p: Vector2) -> Vector2:
	if not in_pocket(p):
		return p
	var at := _cell(p)
	for ring in range(1, 48):
		var best := Vector2.INF
		for j in range(at.y - ring, at.y + ring + 1):
			for i in range(at.x - ring, at.x + ring + 1):
				if maxi(absi(i - at.x), absi(j - at.y)) != ring or i < 0 or j < 0 or i >= _w or j >= _h:
					continue
				if _main[j * _w + i] == 1:
					var q := _center(i, j)
					if best == Vector2.INF or q.distance_squared_to(p) < best.distance_squared_to(p):
						best = q
		if best != Vector2.INF:
			return best
	return p


func _center(i: int, j: int) -> Vector2:
	return _origin + Vector2((i + 0.5) * _px, (j + 0.5) * _px)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - _origin.x) / _px), floori((p.y - _origin.y) / _px))


## 이어진 덩어리(4방향) 중 가장 큰 것만 1. (같은 크기면 먼저 찾은 것.) 칸 하나마다 이웃 배열을 새로 만들지 않고
## 묶음 배열 더미로 훑는다 — 구역 넘기·엄폐 기둥이 설 때마다 다시 만들어 폰에서 끊겼다 (끊김 12-04). 답은 전과 같다.
static func _largest(free: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var n := w * h
	var label := PackedInt32Array()
	label.resize(n)
	label.fill(0)
	var stack := PackedInt32Array()
	stack.resize(n)
	var best_id := 0
	var best_n := 0
	var id := 0
	for s in n:
		if free[s] == 0 or label[s] != 0:
			continue
		id += 1
		var cnt := 0
		var top := 1
		stack[0] = s
		label[s] = id
		while top > 0:
			top -= 1
			var k := stack[top]
			cnt += 1
			var x := k % w
			if x > 0 and free[k - 1] == 1 and label[k - 1] == 0:
				label[k - 1] = id
				stack[top] = k - 1
				top += 1
			if x < w - 1 and free[k + 1] == 1 and label[k + 1] == 0:
				label[k + 1] = id
				stack[top] = k + 1
				top += 1
			if k >= w and free[k - w] == 1 and label[k - w] == 0:
				label[k - w] = id
				stack[top] = k - w
				top += 1
			if k + w < n and free[k + w] == 1 and label[k + w] == 0:
				label[k + w] = id
				stack[top] = k + w
				top += 1
		if cnt > best_n:
			best_n = cnt
			best_id = id
	var out := PackedByteArray()
	out.resize(n)
	out.fill(0)
	if best_id > 0:
		for s in n:
			if label[s] == best_id:
				out[s] = 1
	return out


## 덩어리를 steps칸(8방향) 넓힌다. 첫 걸음은 가장자리 칸(이웃에 빈 칸이 있는 칸)에서만 — 속 칸은 넓혀도 바뀌는 것이 없다. 답은 전과 같다.
static func _grow(src: PackedByteArray, w: int, h: int, steps: int) -> PackedByteArray:
	var out := src.duplicate()
	var front := PackedInt32Array()
	for s in w * h:
		if src[s] == 1 and _has_empty_neighbor(src, w, h, s):
			front.append(s)
	for _step in steps:
		var next := PackedInt32Array()
		for k in front:
			var x := k % w
			var y := k / w
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var nb := ny * w + nx
					if out[nb] == 0:
						out[nb] = 1
						next.append(nb)
		front = next
	return out


static func _has_empty_neighbor(src: PackedByteArray, w: int, h: int, s: int) -> bool:
	var x := s % w
	var y := s / w
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < w and ny < h and src[ny * w + nx] == 0:
				return true
	return false
