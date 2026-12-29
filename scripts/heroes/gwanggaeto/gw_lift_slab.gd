class_name GwLiftSlab
extends GwLiftPlan
## 짝패 '무너지는 땅'의 땅덩이 (37, 사용자 12-29 "통째로 들어올리는 거였는데"): 갈라진 땅이 한 덩이로 번쩍 들렸다가 쾅 떨어지며 부서지고 금만 남는다.
## 윗면은 바닥에 그려진 금의 칸들이 붙은 채 함께 올라간다. 가까운 쪽부터 들려 먼 쪽이 높고, 판정의 판(BrokenGround)이 때리는 동안 꼭대기에 있다가 다섯이 꽂히는 때에 떨어진다.
## 땅이 기다리는 동안 틀마다 조금씩 보고 짜 두고 (친 자리는 셰이더에 싣는다), 들리는 틀에는 둘레의 흙 단면만 짠다. 그림뿐, 판정은 SynergyBrokenGround.

const SLAB := preload("res://shaders/gw_lifted_slab.gdshader")
const HIGH := 116.0  ## 먼 끝이 들리는 높이 (px) · 가까운 끝의 몫. 때와 함께 셰이더와 같은 수
const LOW := 0.74
const UP := 0.1
const WAIT := 0.04   ## 먼 끝이 이만큼 늦게 (초)
const DEEP := 74.0   ## 흙 단면의 가장 두꺼운 데 (px)
const RIM := 0.55    ## 바닥에 놓인 것이 이보다 바깥이면 (맞는 끝의 몫) 그 둘레는 안 들린다. 안쪽 것은 잠깐 덮인다: 피하면 덩이가 깊이 패여 통째로 안 읽힌다
const LEAST := 0.6   ## 바닥에 놓인 것을 피해도 이만큼은 남아야 피한다 (몫)

var from := Vector2.ZERO
var way := Vector2.UP
var shape := PackedVector2Array()  ## 들린 땅의 둘레 (땅 가운데에서의 px)
var near := 0.0
var far := 1.0
var _of := {}     # 칸 → 조각
var _edges := {}  # 칸 → {변 너머의 칸: [[처음 점, 점 수] (그늘), [처음 점, 점 수] (윗면)]}


func _init(p_reach: float, mark: float) -> void:
	super(p_reach, BrokenGround.WAVE, Rect2(), mark)


func look() -> bool:
	if not _begun:
		return super()
	if _todo.is_empty():
		return false
	var id: Vector2i = _todo.pop_back()
	var p := Piece.new()
	for v: Array in _cells.cell(id):
		p.shape.append(v[0])
		p.at += v[0]
	if p.shape.size() > 2 and Array(p.shape).all(func(v: Vector2) -> bool: return v.length() <= reach * 0.985):
		p.at /= p.shape.size()
		p.odd = sin(p.at.x * 0.37 + p.at.y * 0.61)
		pieces.append(p)
		_of[id] = p
		_order.append(p)
	return true


## 조각 하나의 그늘과 윗면. 바깥 변인지는 들리는 틀에 정해진다 (_mark).
func weave() -> bool:
	if _order.is_empty():
		return false
	var p: Piece = _order.pop_back()
	var id: Vector2i = _of.find_key(p)
	var cell := _cells.cell(id)
	var at := {}
	for k in 2:
		var s: Slab = _shade if k == 0 else _body
		var start := s.idx.size()
		for i in cell.size():
			var first := s.pts.size()
			s.side(p, cell[i][0], cell[(i + 1) % cell.size()][0], k * 2.0)
			if k == 0:
				at[cell[i][1]] = []
			at[cell[i][1]].append(Vector2i(first, s.pts.size()))
		p.parts.append(Vector2i(start, s.idx.size()))
	_edges[id] = at
	return true


func _sheets() -> void:
	_shade = Slab.new()
	_body = Slab.new()


## 친 자리 (땅 가운데에서의 px)와 그때의 판.
func aim(at: Vector2, plates: Array[BrokenGround.Plate]) -> void:
	from = at
	way = plates[0].way if not plates.is_empty() else Vector2.UP


func bake(things: Array[Rect2] = []) -> void:
	if mesh != null:
		return
	var kept := _kept(things)
	if kept.is_empty():
		return
	var poly := {}
	near = INF
	far = -INF
	for id: Vector2i in kept:
		poly[id] = _cells.cell(id)
		for v in (_of[id] as Piece).shape:
			near = minf(near, v.dot(way))
			far = maxf(far, v.dot(way))
		for next: Vector2i in _edges[id]:
			if not kept.has(next):
				(_shade as Slab).mark(_edges[id][next][0])
				(_body as Slab).mark(_edges[id][next][1])
	shape = GwQuakeCells.outline(poly)
	if shape.size() < 3:
		return
	var dirt := Slab.new()
	dirt.soil(shape, DEEP)
	mesh = Slab.join([_shade, dirt, _body], kept.keys().map(func(id: Vector2i) -> Piece: return _of[id]))


## 들리는 칸들: 판정이 닿는 땅 (친 자리에서 REACH 안)에서 바닥에 놓인 것이 가장자리에 있으면 그 칸은 두고, 가장 크게 이어진 한 덩이.
func _kept(things: Array[Rect2]) -> Dictionary:
	var all := {}
	for id: Vector2i in _of:
		if (_of[id] as Piece).at.distance_to(from) < BrokenGround.REACH:
			all[id] = true
	all = _whole(all)
	var least := all.size() * LEAST
	for r in things:
		if r.get_center().length() < reach * RIM:
			continue
		var less := all.duplicate()
		var open := false  # 덩이의 가장자리에 닿아 있다: 한가운데를 비우면 구멍이 난다
		for id: Vector2i in all:
			var p: Piece = _of[id]
			p.high = HIGH
			if p.covers([r] as Array[Rect2]):
				less.erase(id)
				open = open or (_edges[id] as Dictionary).keys().any(func(n: Vector2i) -> bool: return not all.has(n))
		if open and less.size() >= least and _whole(less).size() == less.size():
			all = less
	return all


## 이어진 덩이 가운데 가장 큰 것.
func _whole(ids: Dictionary) -> Dictionary:
	var left := ids.duplicate()
	var best := {}
	while not left.is_empty():
		var lump := {}
		var todo: Array = [left.keys()[0]]
		left.erase(todo[0])
		while not todo.is_empty():
			var id: Vector2i = todo.pop_back()
			lump[id] = true
			for n: Vector2i in _edges[id]:
				if left.erase(n):
					todo.append(n)
		if lump.size() > best.size():
			best = lump
	return best


func settled() -> float:
	return BrokenGround.DOWN_AT


func shader() -> Shader:
	return SLAB


func dress(m: ShaderMaterial) -> void:
	for k: StringName in [&"from", &"way", &"near", &"far"]:
		m.set_shader_parameter(k, get(k))
	m.set_shader_parameter("mid", shape[0].x if shape.size() < 3 else Slab.span(shape).get_center().x)
	m.set_shader_parameter("seal", hole.size.x * 0.5)


## 땅 가운데에서 at인 자리가 t초에 들린 높이 (px). 셰이더와 같은 셈: 위에 선 몸이 이만큼 함께 올라간다 (GwSlabRide).
func height(at: Vector2, t: float) -> float:
	var k := clampf((at.dot(way) - near) / maxf(far - near, 1.0), 0.0, 1.0)
	return HIGH * lerpf(LOW, 1.0, k) * risen(t, k)


static func risen(t: float, k: float) -> float:
	var a := t - WAIT * k
	if a <= 0.0:
		return 0.0
	var h := 0.9 * (1.0 - pow(1.0 - minf(a / UP, 1.0), 3.0)) + 0.1 * sin(PI * clampf((a - 0.6 * UP) / 0.3, 0.0, 1.0))
	var d := clampf((t - BrokenGround.FALL_AT) / BrokenGround.DROP, 0.0, 1.0)
	return h * (1.0 - d * d)


## 덩이의 그물 (셰이더 머리글의 짜임).
class Slab extends Sheet:
	func put(v: Vector2, inner: float, kind: float, thick: float, rnd: float) -> void:
		pts.append(Vector3(v.x, v.y, 0.0))
		uvs.append(v)
		more.append_array([inner, kind, thick, 0.0])
		cols.append(Color(rnd, 0.0, 0.0))

	## 조각의 변 하나와 가운데가 이루는 세모.
	func side(p: Piece, a: Vector2, b: Vector2, kind: float) -> void:
		var hub := pts.size()
		var n := maxi(roundi(a.distance_to(b) / STEP), 1)
		var rnd := 0.5 + 0.5 * p.odd
		put(p.at, absf(a.direction_to(b).cross(p.at - a)), kind, 0.0, rnd)
		for i in n + 1:
			put(a.lerp(b, float(i) / n), 0.0, kind, 0.0, rnd)
			if i > 0:
				idx.append_array([hub, hub + i, hub + i + 1])

	## 이 점들은 덩이의 바깥 변이다.
	func mark(some: Vector2i) -> void:
		for i in range(some.x, some.y):
			cols[i].g = 1.0

	static func span(line: PackedVector2Array) -> Rect2:
		var box := Rect2(line[0], Vector2.ZERO)
		for v in line:
			box = box.expand(v)
		return box

	## 이쪽을 보는 변마다 흙 단면. 밑은 가운데가 깊은 사발 꼴에 저마다 들쭉날쭉: 양 끝이 자로 자른 세로줄로 서지 않는다.
	func soil(line: PackedVector2Array, deep: float) -> void:
		var box := span(line)
		var rows := []
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			if b.x < a.x - 0.5:  # 둘레는 시계 방향: 아래를 보는 변은 왼쪽으로 간다
				rows.append([a, b])
		rows.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y + p[1].y < q[0].y + q[1].y)
		for r: Array in rows:
			var n := maxi(roundi((r[0] as Vector2).distance_to(r[1]) / STEP), 1)
			for j in n + 1:
				var v := (r[0] as Vector2).lerp(r[1], float(j) / n)
				var x := (v.x - box.get_center().x) / maxf(box.size.x * 0.5, 1.0)
				var thick := deep * sqrt(maxf(1.0 - x * x, 0.0)) * (0.82 + 0.2 * sin(v.x * 0.037 + 1.3) + 0.12 * sin(v.x * 0.091))
				put(v - Vector2(0.0, TUCK), 0.0, 1.0, thick + TUCK, 0.0)
				put(v - Vector2(0.0, TUCK), 1.0, 1.0, thick + TUCK, 0.0)
				if j > 0:
					var k := pts.size() - 4
					idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])

	## 여러 겹을 차례로 한 그물에. 조각이 있는 겹은 남은 조각의 면만.
	static func join(layers: Array, kept: Array) -> ArrayMesh:
		var out := Slab.new()
		for k in layers.size():
			var s: Slab = layers[k]
			var from := out.pts.size()
			out.pts.append_array(s.pts)
			out.uvs.append_array(s.uvs)
			out.more.append_array(s.more)
			out.cols.append_array(s.cols)
			if k == 1:
				for i in s.idx:
					out.idx.append(from + i)
				continue
			for p: Piece in kept:
				for i in range(p.parts[mini(k, 1)].x, p.parts[mini(k, 1)].y):
					out.idx.append(from + s.idx[i])
		return out.build(HIGH + 20.0)
