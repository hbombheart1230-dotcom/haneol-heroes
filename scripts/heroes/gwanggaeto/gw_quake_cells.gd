class_name GwQuakeCells
extends RefCounted
## 정복자가 갈라 놓은 땅(gw_quake_plate)의 판 칸을 셈으로 되짚는다 (33): 셰이더와 같은 씨앗·같은 셈이라, 들리는 큰 판이 바닥에 그려진 금을 따라 뜯긴다.
## 칸 하나 = [[꼭짓점, 그다음 변 너머의 칸], …] (화면에서 시계 방향). 그림뿐, 난수 없음 (시험).

const CELL := Vector2(86.0, 68.8)  ## 셰이더의 cell, cell × 0.8
const FAR := 200.0
const NONE := Vector2i(9999, 9999)
const JOIN := 2.5  ## 이어진 변으로 보는 틈 (px)

var _seed := 0.0
var _sites := {}  # 이미 셈한 칸의 가운데
var _polys := {}  # 이미 자른 칸의 둘레


func _init(p_seed: float) -> void:
	_seed = p_seed


## 칸의 가운데 (땅 가운데에서의 px). 셰이더의 spot()과 같은 셈.
func site(c: Vector2i) -> Vector2:
	if not _sites.has(c):
		_sites[c] = _site(c)
	return _sites[c]


func _site(c: Vector2i) -> Vector2:
	var px := c.x + _seed * 37.7
	var py := c.y + _seed * 17.3
	var a := Vector3(fposmod(px * 0.1031, 1.0), fposmod(py * 0.103, 1.0), fposmod(px * 0.0973, 1.0))
	a += Vector3.ONE * a.dot(Vector3(a.y, a.z, a.x) + Vector3.ONE * 33.33)
	var in_cell := Vector2(absf(fposmod((a.x + a.y) * a.z, 1.0) * 2.0 - 1.0), absf(fposmod((a.x + a.z) * a.y, 1.0) * 2.0 - 1.0))  # 접어서 잇는다: 0과 1의 사이를 넘는 작은 어긋남에 칸이 튀지 않게
	return (Vector2(c) + Vector2(0.25 + 0.5 * posmod(c.y, 2), 0.25) + 0.5 * in_cell - Vector2.ONE * _seed * 19.0) * CELL  # 한 줄 걸러 반 칸 어긋난다 (네모 칸이 안 생기게)


## 가운데가 안쪽 near ~ 바깥 far (px) 사이인 칸들.
func between(near: float, far: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := Vector2i((Vector2.ONE * _seed * 19.0 - Vector2.ONE * far / CELL).floor()) - Vector2i(2, 1)
	var to := Vector2i((Vector2.ONE * _seed * 19.0 + Vector2.ONE * far / CELL).ceil())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var r := site(Vector2i(x, y)).length()
			if r >= near and r <= far:
				out.append(Vector2i(x, y))
	return out


## 칸의 둘레: 이웃과의 가운데 줄로 차례로 자른다.
func cell(c: Vector2i) -> Array:
	if not _polys.has(c):
		_polys[c] = _clip(c)
	return _polys[c]


func _clip(c: Vector2i) -> Array:
	var m := site(c)
	var poly := [[m + Vector2(-FAR, -FAR), NONE], [m + Vector2(FAR, -FAR), NONE], [m + Vector2(FAR, FAR), NONE], [m + Vector2(-FAR, FAR), NONE]]
	for y in range(-2, 3):
		for x in range(-2, 3):
			if x == 0 and y == 0:
				continue
			var other := c + Vector2i(x, y)
			var o := site(other)
			poly = _cut(poly, (m + o) * 0.5, m.direction_to(o), other)
	return poly


static func _cut(poly: Array, at: Vector2, n: Vector2, other: Vector2i) -> Array:
	var out := []
	for i in poly.size():
		var a: Vector2 = poly[i][0]
		var b: Vector2 = poly[(i + 1) % poly.size()][0]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da <= 0.0:
			out.append(poly[i])
		if da * db < 0.0:
			out.append([a.lerp(b, da / (da - db)), other if da < 0.0 else poly[i][1]])
	return out


## 칸 여럿(칸 → cell)을 한 덩어리로 이은 둘레. 떨어져 있거나 구멍이 나면 빈 것.
static func outline(cells: Dictionary) -> PackedVector2Array:
	var edges := []
	for c: Vector2i in cells:
		var poly: Array = cells[c]
		for i in poly.size():
			var a: Vector2 = poly[i][0]
			var b: Vector2 = poly[(i + 1) % poly.size()][0]
			if not cells.has(poly[i][1]) and a.distance_to(b) > 1.0:
				edges.append([a, b])
	var out := PackedVector2Array()
	if edges.is_empty():
		return out
	var first: Array = edges.pop_front()
	out.append(first[0])
	var tip: Vector2 = first[1]
	while not edges.is_empty():
		var best := 0
		for j in edges.size():
			if tip.distance_squared_to(edges[j][0]) < tip.distance_squared_to(edges[best][0]):
				best = j
		var e: Array = edges.pop_at(best)
		if tip.distance_to(e[0]) > JOIN:
			return PackedVector2Array()
		out.append(e[0])
		tip = e[1]
	return out if tip.distance_to(out[0]) <= JOIN else PackedVector2Array()


## 둘레의 모든 변이 다 보이는 자리의 가운데 (부채로 나눠 그릴 축). 없으면 INF.
static func hub(shape: PackedVector2Array, inset: float) -> Vector2:
	var box := Rect2(shape[0], Vector2.ZERO)
	for v in shape:
		box = box.expand(v)
	var seen := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for i in shape.size():
		var a := shape[i]
		var d := shape[(i + 1) % shape.size()] - a
		if d.length() < 3.0:
			continue
		var n := Vector2(d.y, -d.x).normalized()
		seen = BrokenGround._cut(seen, a - n * inset, n)
		if seen.size() < 3:
			return Vector2.INF
	var mid := Vector2.ZERO
	for v in seen:
		mid += v / seen.size()
	return mid
