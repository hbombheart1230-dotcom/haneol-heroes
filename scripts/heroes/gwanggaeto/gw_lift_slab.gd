class_name GwLiftSlab
extends GwLiftPlan
## 짝패 '무너지는 땅'의 땅덩이 (37, 사용자 12-29 "통째로 들어올리는 거였는데"): 갈라진 땅이 한 덩이로 번쩍 들렸다가 쾅 떨어지며 부서지고 금만 남는다.
## 둘레는 금의 칸을 따라 구불거리지 않고 큰 면 몇 개로 끊긴다 (칸 둘레 그대로는 천 주름, 구덩이로 읽혔다). 윗면에는 바닥에 그려진 금이 그대로 실려 올라간다. 가까운 쪽부터 들려 먼 쪽이 높고, 판정의 판(BrokenGround)이 때리는 동안 꼭대기에 있다가 다섯이 꽂히는 때에 떨어진다.
## 땅이 기다리는 동안 틀마다 조금씩 보고 짜 두고 (친 자리는 셰이더에 싣는다), 들리는 틀에는 둘레의 흙 단면만 짠다. 그림뿐, 판정은 SynergyBrokenGround.

const SLAB := preload("res://shaders/gw_lifted_slab.gdshader")
const HIGH := 124.0  ## 먼 끝이 들리는 높이 (px) · 가까운 끝의 몫. 때와 함께 셰이더와 같은 수
const LOW := 0.86
const UP := 0.1
const WAIT := 0.04   ## 먼 끝이 이만큼 늦게 (초)
const DEEP := 78.0   ## 흙 단면의 가장 두꺼운 데 (px)
const RIM := 0.55    ## 바닥에 놓인 것이 이보다 바깥이면 (맞는 끝의 몫) 그 바로 앞에서 곧게 끊는다. 안쪽 것은 잠깐 덮인다: 피하면 덩이가 반토막 난다
const RAGGED := Vector2(0.86, 0.95)  ## 둘레가 드나드는 데 (맞는 끝의 몫): 판정의 원에 가깝게, 매끈한 원은 아니게
const NOTCH := 58.0  ## 둘레가 이보다 얕게 패였으면 메우고, 이보다 (BLUNT) 무디게 꺾인 모서리는 편다 (px)
const BLUNT := 6.0
const INSET := 12.0  ## 부채의 축은 모든 변에서 이만큼 안쪽 (px)
const HALO := 54.0   ## 덩이 둘레에 번지는 그늘의 폭 (px): 윗면이 둘레 땅과 같은 색이라 이것으로 뜬 것이 읽힌다
const BROW := 9.0    ## 어두운 바닥에서 뒤쪽 테두리에 얹는 밝은 결의 자리 (px)
const FADE := 0.3    ## 떨어진 뒤 벌어진 둘레가 아물며 제 바닥으로 스며드는 시간 (초, 셰이더의 SEEP)
const FEW := 6         ## 이만큼까지만 피한다 (불난 풀밭은 타는 칸마다 하나씩이라 한 틀에 셈이 몰린다)
const LEAST := 0.7   ## 바닥에 놓인 것을 피해도 이만큼은 남아야 피한다 (몫)

var from := Vector2.ZERO
var way := Vector2.UP
var shape := PackedVector2Array()  ## 들린 땅의 둘레 (땅 가운데에서의 px)
var near := 0.0
var far := 1.0
var _of := {}     # 칸 → 조각
var _next := {}   # 칸 → 변 너머의 칸들


func _init(p_reach: float, mark: float) -> void:
	super(p_reach, BrokenGround.WAVE, Rect2(), mark)


func look() -> bool:
	if not _begun:
		return super()
	if _todo.is_empty():
		return false
	var id: Vector2i = _todo.pop_back()
	var p := Piece.new()
	for v: Array in _cell(id):
		p.shape.append(v[0])
		p.at += v[0]
	if p.shape.size() > 2:
		p.at /= p.shape.size()
		p.odd = sin(p.at.x * 0.37 + p.at.y * 0.61)
		pieces.append(p)
		_of[id] = p
		_order.append(p)
	return true


## 칸의 둘레: 땅 끝에 걸친 칸은 그 끝에서 뜯긴다 (통째로 빼면 판정보다 네댓 걸음 안쪽만 들려, 안 들린 땅 위의 적이 맞았다).
func _cell(id: Vector2i) -> Array:
	return _cells.cell(id).map(func(v: Array) -> Array:
		var at: Vector2 = v[0]
		var a := at.angle() + _cells._seed * TAU
		return [at.limit_length(reach * lerpf(RAGGED.x, RAGGED.y, 0.5 + 0.3 * sin(a * 5.0) + 0.2 * sin(a * 11.0 + 2.0))), v[1]])


## 조각 하나의 윗면.
func weave() -> bool:
	if _order.is_empty():
		return false
	var p: Piece = _order.pop_back()
	var id: Vector2i = _of.find_key(p)
	var cell := _cell(id)
	var s: Slab = _body
	var start := s.idx.size()
	_next[id] = cell.map(func(v: Array) -> Vector2i: return v[1])
	for i in cell.size():
		s.side(p.at, cell[i][0], cell[(i + 1) % cell.size()][0], 2.0, 0.5 + 0.5 * p.odd)
	p.parts.append(Vector2i(start, s.idx.size()))
	return true


func _sheets() -> void:
	_body = Slab.new()


## 친 자리 (땅 가운데에서의 px)와 그때의 판.
func aim(at: Vector2, plates: Array[BrokenGround.Plate]) -> void:
	from = at
	way = plates[0].way if not plates.is_empty() else Vector2.UP


func bake(things: Array[Rect2] = []) -> void:
	if mesh != null:
		return
	var kept := _kept()
	if kept.is_empty():
		return
	var poly := {}
	for id: Vector2i in kept:
		poly[id] = _cell(id)
	shape = facets(GwQuakeCells.outline(poly))
	if shape.size() > 2:
		shape = facets(_spare(kept, things))
	if shape.size() < 3 or middle(shape) == Vector2.INF:
		return
	near = INF
	far = -INF
	for v in shape:
		near = minf(near, v.dot(way))
		far = maxf(far, v.dot(way))
	var under := Slab.new()
	under.halo(shape, HALO)
	under.lid(shape, 0.0)
	under.soil(shape, DEEP)
	under.lid(shape, 2.0)
	mesh = Slab.join(under, _body, kept.keys().map(func(id: Vector2i) -> Piece: return _of[id]), shape)


## 칸을 따라 구불거리는 둘레를 큰 면 몇 개로: 얕게 패인 데는 메우고 무딘 모서리는 편다. 한자리에서 다 보이지 않으면 얕은 것부터 메워 간다.
static func facets(line: PackedVector2Array) -> PackedVector2Array:
	var out := line.duplicate()
	while out.size() > 4:
		var best := -1
		var least := 1.0
		for i in out.size():
			var a := out[posmod(i - 1, out.size())]
			var b := out[(i + 1) % out.size()]
			var off := (out[i] - a).cross(a.direction_to(b))  # 0보다 크면 바깥으로 나온 모서리
			var k := off / BLUNT if off > 0.0 else -off / NOTCH
			if k < least:
				least = k
				best = i
		if best < 0:
			break
		out.remove_at(best)
	while out.size() > 4 and middle(out) == Vector2.INF:
		var flat := -1
		var least := INF
		for i in out.size():
			var a := out[posmod(i - 1, out.size())]
			var into := (a - out[i]).cross(a.direction_to(out[(i + 1) % out.size()]))
			if into >= 0.0 and into < least:
				least = into
				flat = i
		if flat < 0:  # 깊은 홈이 바늘처럼 접혔다: 홈의 끝 (땅 가운데에 가장 가까운 점)을 없앤다
			for i in out.size():
				if flat < 0 or out[i].length() < out[flat].length():
					flat = i
		out.remove_at(flat)
	return out


## 둘레의 모든 변이 보이는 자리 (부채로 나눠 그릴 축): 꼭짓점의 가운데, 거기서 안 보이는 변이 있으면 다 보이는 자리의 가운데. 없으면 INF.
static func middle(line: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in line:
		c += v / line.size()
	for i in line.size():
		if (line[i] - c).cross(line[(i + 1) % line.size()] - c) <= 0.0:
			return GwQuakeCells.hub(line, INSET)
	return c


## 들리는 칸들: 판정이 닿는 땅 (친 자리에서 REACH 안) 가운데 가장 크게 이어진 한 덩이.
func _kept() -> Dictionary:
	var all := {}
	for id: Vector2i in _of:
		if (_of[id] as Piece).at.distance_to(from) < BrokenGround.REACH:
			all[id] = true
	return _whole(all)


## 가장자리 바닥에 놓인 것 바로 앞에서 덩이를 곧은 변 하나로 끊는다 (그것을 피해 홈을 파면 외딴 검은 구덩이로 보였다): 땅이 가장 많이 남는 쪽으로. 너무 잘리거나 영웅이 덩이 밖에 서게 되면 그대로 두고 잠깐 덮는다 (땅이 위로 들리니 먼 쪽에 놓인 것이 흔히 그렇다).
func _spare(kept: Dictionary, things: Array[Rect2]) -> PackedVector2Array:
	var least := area(shape) * LEAST
	var stands := Geometry2D.is_point_in_polygon(from, shape)
	var out := shape
	var lines := []
	var seen := 0
	for r in things:
		var shut := r.grow(-6.0).grow_side(SIDE_BOTTOM, HIGH)  # 이 땅이 들리면 그것을 덮는다
		if seen >= FEW or r.get_center().length() < reach * RIM or not shut.intersects(Slab.span(out)):
			continue
		seen += 1
		var best := PackedVector2Array()
		var most := least
		var line := []
		for i in 24:
			var n := Vector2.from_angle(TAU * i / 24.0)
			var at := Vector2(shut.end.x if n.x < 0.0 else shut.position.x, shut.end.y if n.y < 0.0 else shut.position.y)
			var cut := BrokenGround._cut(out, at, n)
			if area(cut) > most and not (stands and (from - at).dot(n) > 0.0):
				best = cut
				most = area(cut)
				line = [at, n]
		if best.is_empty() or most > area(out) - 1.0:
			continue
		out = best
		lines.append(line)
	for id: Vector2i in kept.keys() if not lines.is_empty() else []:
		_trim(kept, id, lines)
	return out


## 끊긴 변에 걸친 조각은 거기까지만.
func _trim(kept: Dictionary, id: Vector2i, lines: Array) -> void:
	var p: Piece = _of[id]
	var left := p.shape
	for l: Array in lines:
		left = BrokenGround._cut(left, l[0], l[1])
	if left == p.shape:
		return
	if left.size() < 3:
		kept.erase(id)
		return
	p.shape = left
	p.at = Vector2.ZERO
	for v in left:
		p.at += v / left.size()
	var s: Slab = _body
	var start := s.idx.size()
	for i in left.size():
		s.side(p.at, left[i], left[(i + 1) % left.size()], 2.0, 0.5 + 0.5 * p.odd)
	p.parts[0] = Vector2i(start, s.idx.size())


static func area(line: PackedVector2Array) -> float:
	var out := 0.0
	for i in line.size():
		out += line[i].cross(line[(i + 1) % line.size()]) * 0.5
	return out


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
			for n: Vector2i in _next[id]:
				if left.erase(n):
					todo.append(n)
		if lump.size() > best.size():
			best = lump
	return best


func settled() -> float:
	return BrokenGround.DOWN_AT


func fade() -> float:
	return FADE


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
	func put(v: Vector2, inner: float, kind: float, thick: float, rnd: float, rim := 0.0, lit := 1.0) -> void:
		pts.append(Vector3(v.x, v.y, 0.0))
		uvs.append(v)
		more.append_array([inner, kind, thick, 0.0])
		cols.append(Color(rnd, rim, lit * 0.8))  # 빛깔 칸은 1에서 잘린다

	## 변 하나와 가운데 c가 이루는 세모.
	func side(c: Vector2, a: Vector2, b: Vector2, kind: float, rnd: float, rim := 0.0) -> void:
		var hub := pts.size()
		var n := maxi(roundi(a.distance_to(b) / STEP), 1)
		put(c, absf(a.direction_to(b).cross(c - a)), kind, 0.0, rnd, rim)
		for i in n + 1:
			put(a.lerp(b, float(i) / n), 0.0, kind, 0.0, rnd, rim)
			if i > 0:
				idx.append_array([hub, hub + i, hub + i + 1])

	## 덩이의 윗면 (2) 또는 비워진 자리 (0).
	func lid(line: PackedVector2Array, kind: float) -> void:
		var c := GwLiftSlab.middle(line)
		for i in line.size():
			side(c, line[i], line[(i + 1) % line.size()], kind, 0.0, 1.0)

	## 들린 덩이 뒤로 번지는 그늘 띠.
	func halo(line: PackedVector2Array, wide: float) -> void:
		var first := pts.size()
		var c := GwLiftSlab.middle(line)
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var n := maxi(roundi(a.distance_to(b) / STEP), 1)
			for j in n:
				var v := a.lerp(b, float(j) / n)
				put(v, 0.0, 3.0, 0.0, 0.0)
				put(v + c.direction_to(v) * wide, 1.0, 3.0, 0.0, 0.0)
		var many := pts.size() - first
		for k in range(0, many, 2):
			var q := (k + 2) % many
			idx.append_array([first + k, first + k + 1, first + q + 1, first + k, first + q + 1, first + q])

	## 등 돌린 (먼) 변의 윗면에 밝은 결 한 줄 (4): 어두운 바닥에서는 뒤쪽 테두리가 둘레에 묻힌다 (메인 12-30).
	func brow(line: PackedVector2Array) -> void:
		var c := GwLiftSlab.middle(line)
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var far := (b.x - a.x) / a.distance_to(b)  # 둘레는 시계 방향: 위를 보는 변은 오른쪽으로 간다
			if far < 0.1:
				continue
			var n := maxi(roundi(a.distance_to(b) / STEP), 1)
			for j in n + 1:
				var v := a.lerp(b, float(j) / n)
				put(v, 0.0, 4.0, 0.0, far)
				put(v + v.direction_to(c) * BROW, 1.0, 4.0, 0.0, far)
				if j > 0:
					var k := pts.size() - 4
					idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])

	## 쾅 떨어지는 순간 앞쪽 둘레에서 바깥으로 낮게 밀려나는 흙먼지 (5): 그 자리 바닥 색 (흙빛 그림은 노량에서 얼룩으로 떴다, 메인 12-30).
	func dust(line: PackedVector2Array) -> void:
		for i in line.size():
			if line[i].y <= 0.0 and i % 2 == 1:
				continue
			var k := pts.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				put(line[i] * 0.97, q.x, 5.0, q.y, 0.5 + 0.5 * sin(i * 2.4))
			idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

	static func span(line: PackedVector2Array) -> Rect2:
		var box := Rect2(line[0], Vector2.ZERO)
		for v in line:
			box = box.expand(v)
		return box

	## 이쪽을 보는 변마다 흙 단면. 면마다 빛 받는 만큼 밝기가 달라 덩이로 읽힌다. 밑은 가운데가 깊은 사발 꼴에 저마다 들쭉날쭉: 양 끝이 자로 자른 세로줄로 서지 않는다.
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
			var d := (r[0] as Vector2).direction_to(r[1])
			var lit := 0.78 + 0.34 * Vector2(d.y, -d.x).dot(Vector2(-0.6, 0.8))
			var n := maxi(roundi((r[0] as Vector2).distance_to(r[1]) / STEP), 1)
			for j in n + 1:
				var v := (r[0] as Vector2).lerp(r[1], float(j) / n)
				var x := (v.x - box.get_center().x) / maxf(box.size.x * 0.5, 1.0)
				var thick := deep * sqrt(maxf(1.0 - x * x, 0.0)) * (0.76 + 0.18 * sin(v.x * 0.037 + 1.3) + 0.17 * sin(v.x * 0.091) + 0.14 * sin(v.x * 0.19 + 0.7))
				for k in 2:
					put(v - Vector2(0.0, TUCK), k, 1.0, thick + TUCK, 0.0, 0.0, lit)
				if j > 0:
					var k := pts.size() - 4
					idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])

	## 덩이 위에, 남은 조각의 윗면만 (사이로 금이 보인다).
	static func join(under: Slab, top: Slab, kept: Array, line: PackedVector2Array) -> ArrayMesh:
		var first := under.pts.size()
		under.pts.append_array(top.pts)
		under.uvs.append_array(top.uvs)
		under.more.append_array(top.more)
		under.cols.append_array(top.cols)
		for p: Piece in kept:
			for i in range(p.parts[0].x, p.parts[0].y):
				under.idx.append(first + top.idx[i])
		under.brow(line)
		under.dust(line)
		return under.build(HIGH + 20.0)
