class_name ReachField
extends RefCounted
## 영웅이 닿는 곳 (2026-12-04 한산 짐 상자 너머 총수, 사용자 폰 14.1): 적은 몸이 작아 막는 원과 원·벽 사이 주머니에
## 들어가지만 영웅은 못 들어간다. 그 자리에 선 사수는 영웅이 못 닿는 데서 계속 쏘고, 물결도 안 끝난다.
## 칸(CELL px)마다: 걸을 곳 안이고 모든 원에서 (반지름 + 영웅 몸 반지름) 밖이면 영웅 가운데가 설 수 있다.
## 그중 가장 큰 이어진 덩어리 = 영웅이 다니는 곳. 거기서 몸 반지름 + 한 칸 안 = 닿는 곳. 그 밖이 주머니.
## 엔진 AStarGrid2D는 두 점 사이 길만 주고 이어진 덩어리를 안 줘서, 칸 훑기(BFS)를 짧게 직접 한다. 난수를 쓰지 않는다.

const CELL := 16.0

var _origin := Vector2.ZERO
var _w: int = 0
var _h: int = 0
var _main := PackedByteArray()  # 1 = 영웅 가운데가 설 수 있는 가장 큰 덩어리
var _reach := PackedByteArray()  # 1 = 닿는 곳 (덩어리 + 몸 반지름)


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
	f._w = int(ceil(box.size.x / CELL)) + 1
	f._h = int(ceil(box.size.y / CELL)) + 1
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
	f._reach = _grow(f._main, f._w, f._h, int(ceil(hero_r / CELL)) + 1)
	return f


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
	return _origin + Vector2((i + 0.5) * CELL, (j + 0.5) * CELL)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - _origin.x) / CELL), floori((p.y - _origin.y) / CELL))


## 이어진 덩어리(4방향) 중 가장 큰 것만 1.
static func _largest(free: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(0)
	var best_id := 0
	var best_n := 0
	var id := 0
	for s in w * h:
		if free[s] == 0 or label[s] != 0:
			continue
		id += 1
		var n := 0
		var q := [s]
		label[s] = id
		while not q.is_empty():
			var k: int = q.pop_back()
			n += 1
			for nb in [k - 1, k + 1, k - w, k + w]:
				if nb < 0 or nb >= w * h or (absi(k - nb) == 1 and nb / w != k / w):
					continue
				if free[nb] == 1 and label[nb] == 0:
					label[nb] = id
					q.append(nb)
		if n > best_n:
			best_n = n
			best_id = id
	var out := PackedByteArray()
	out.resize(w * h)
	for s in w * h:
		out[s] = 1 if best_id > 0 and label[s] == best_id else 0
	return out


## 덩어리를 steps칸(8방향) 넓힌다.
static func _grow(src: PackedByteArray, w: int, h: int, steps: int) -> PackedByteArray:
	var out := src.duplicate()
	var front: Array = []
	for s in w * h:
		if src[s] == 1:
			front.append(s)
	for _step in steps:
		var next: Array = []
		for k: int in front:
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
