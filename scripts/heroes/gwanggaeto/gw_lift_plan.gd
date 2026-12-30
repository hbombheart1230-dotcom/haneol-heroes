class_name GwLiftPlan
extends RefCounted
## 들렸다 내려앉는 땅의 셈 (GwLiftedGround의 그물): 정복자가 갈라 놓은 금의 칸(GwQuakeCells)마다 조각 하나. 가운데서 바깥으로 들리고, 피해가 지나는 때
## 가장 높고, 잠깐 버틴 뒤 바깥부터 내려앉는다. 한 틀에 몰리지 않게 틀마다 look, weave를 조금씩, 들리는 틀에 bake. 난수 없음 (시험).
## 짝패 무너지는 땅은 통째로 들린다 (GwLiftSlab).

const TOP := 120.0   ## 색에 담는 높이의 끝 · 때의 끝 (셰이더의 TOP · LATE)
const LATE := 1.0
const RISE := 0.09   ## 셰이더의 RISE · DROP
const DROP := 0.09
const SPREAD := Vector2(36.0, 66.0)  ## 바깥 끝이 들리는 높이 (px, 가운데 → 맞는 끝): 번지는 땅
const FULL := Vector2(30.0, 54.0)    ## 완성 솟는 땅: 낮게
const LEAN := 0.3    ## 조각의 안쪽 끝은 (1 - 2 LEAN)만큼만 들린다
const OUTER := 0.86  ## 가장 바깥 조각의 자리 (맞는 끝의 몫)
const HOLD := 0.05   ## 가장 바깥 조각이 정점에 선 뒤 버티는 시간 (초): 길면 다 들린 채 멈춘 것으로 보였다 (메인 12-29)
const FALLING := 0.2 ## 바깥이 앉기 시작해 가운데가 앉기 시작할 때까지 (초)
const NICK := 1300.0 ## 이보다 작게 (px²) 옥새에 걸친 칸은 들린다 (옥새가 위에 그려진다)
const STEP := 13.0   ## 둘레를 나누는 간격과 어긋나는 깊이 (px)
const JAG := 3.0
const TUCK := 11.0   ## 흙 단면이 윗면 밑으로 들어간 만큼 (px): 뜯긴 가장자리 사이로 흙이 보인다
const CAST := Vector2(4.0, 13.0)  ## 그늘이 앞으로 밀리는 거리 (px)

var pieces: Array[Piece] = []
var mesh: ArrayMesh
var reach := 0.0
var time := 0.0
var hole := Rect2()
var high := SPREAD
var _cells: GwQuakeCells
var _todo: Array[Vector2i] = []
var _order: Array[Piece] = []  # 아직 안 짠 조각
var _shade: Sheet  # 그늘은 모든 조각보다 먼저 그린다
var _body: Sheet
var _begun := false


## 조각 하나.
class Piece extends RefCounted:
	var shape: PackedVector2Array
	var at: Vector2    ## 모든 변이 보이는 가운데 (땅 가운데에서의 px)
	var way: Vector2   ## 바깥쪽
	var size := 1.0
	var high := 0.0
	var when := 0.0    ## 들리기 시작하는 때 (초)
	var fall := 0.0    ## 내려앉기 시작하는 때
	var odd := 0.0     ## -1 ~ 1
	var parts: Array[Vector2i] = []  ## 그늘, 몸이 그물의 어디인지 (면 번호의 처음과 끝)

	## 들린 채로 이것들 가운데 하나라도 덮나.
	func covers(things: Array[Rect2]) -> bool:
		var box := Rect2(shape[0], Vector2.ZERO)
		for v in shape:
			box = box.expand(v)
		box = box.grow(-6.0).grow_side(SIDE_TOP, high)
		return things.any(func(r: Rect2) -> bool: return r.intersects(box))

	## 이 자리가 들리는 몫: 바깥 끝이 1.
	func lift(v: Vector2) -> float:
		return clampf(1.0 - LEAN + LEAN * (v - at).dot(way) / size, 0.0, 1.0)


## p_reach = 맞는 끝 (px), p_time = 물결이 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 그 땅은 안 들린다. mark = 갈라진 땅의 씨앗.
func _init(p_reach: float, p_time: float, seal: Rect2, mark: float, p_high: Vector2 = SPREAD) -> void:
	reach = p_reach
	time = p_time
	hole = seal
	high = p_high
	_cells = GwQuakeCells.new(mark)
	_sheets()


func _sheets() -> void:
	_shade = Sheet.new()
	_body = Sheet.new()


## 칸 하나를 보거나 조각 하나를 짠다. 더 할 것이 없으면 false.
func step() -> bool:
	return look() or weave()


## 칸 하나를 본다: 들 수 있으면 조각이 된다. 다 봤으면 false.
func look() -> bool:
	if not _begun:
		_begun = true
		_todo = _cells.between(0.0, reach * 0.97)
		return true
	if _todo.is_empty():
		return false
	var mine := _cells.cell(_todo[-1])
	var shape := GwQuakeCells.outline({_todo.pop_back(): mine})
	var hub := GwQuakeCells.hub(shape, 8.0) if shape.size() > 2 else Vector2.INF
	if hub.is_finite() and shape.size() > 2 and Array(shape).all(func(v: Vector2) -> bool: return v.length() <= reach * 0.985) and not under(shape, hole):
		var p := Piece.new()
		p.odd = sin(hub.x * 0.37 + hub.y * 0.61)
		p.shape = shape
		p.at = hub
		_fit(p)
		pieces.append(p)
		_order.append(p)
	return true


## 조각 하나를 그물에 싣는다. 다 실었으면 false.
func weave() -> bool:
	if _order.is_empty():
		return false
	var p: Piece = _order.pop_back()
	var from := Vector2i(_shade.idx.size(), _body.idx.size())
	_shade.fan(p, _outline(p, 0.0), 0.0, CAST * minf(p.high / SPREAD.y, 1.0))
	var edge := _outline(p, JAG)
	_body.walls(p, edge)
	_body.fan(p, edge, 1.0, Vector2.ZERO)
	p.parts = [Vector2i(from.x, _shade.idx.size()), Vector2i(from.y, _body.idx.size())]
	return true


## 이 조각의 높이와 기운 쪽과 때.
func _fit(p: Piece) -> void:
	var far := clampf(p.at.length() / reach, 0.0, 1.0)
	_lean(p, p.at)
	p.high = lerpf(high.x, high.y, far) * (1.0 + 0.24 * p.odd)
	p.when = maxf(time * far - RISE, 0.0)  # 피해가 지나는 때에 가장 높다
	p.fall = time * OUTER + HOLD + FALLING * (1.0 - minf(far / OUTER, 1.0)) + 0.02 * p.odd


## out(영웅에게서 조각으로)의 바깥이 높게, 조각마다 조금씩 다르게.
static func _lean(p: Piece, out: Vector2) -> void:
	p.way = (out.normalized() if out.length() > 20.0 else Vector2.UP).rotated(0.35 * sin(p.at.x * 0.53 - p.at.y * 0.29))
	p.size = 1.0
	for v in p.shape:
		p.size = maxf(p.size, absf((v - p.at).dot(p.way)))


## 다 짠 뒤 한 그물로 (한 번만). things = 바닥에 놓인 것들 (땅 가운데에서의 px): 덮게 될 조각은 뺀다.
func bake(things: Array[Rect2] = []) -> void:
	if mesh != null:
		return
	var kept := pieces.filter(func(p: Piece) -> bool: return not p.covers(things))
	if not kept.is_empty():
		kept.sort_custom(func(a: Piece, b: Piece) -> bool: return a.at.y < b.at.y)  # 먼 조각부터
		mesh = _shade.mesh(_body, kept)


## 마지막 조각이 다 앉는 때 (초).
func settled() -> float:
	return pieces.reduce(func(t: float, p: Piece) -> float: return maxf(t, p.fall), 0.0) + DROP


## 앉은 뒤 제 바닥으로 스며드는 시간 (초).
func fade() -> float:
	return GwLiftedGround.FADE


func shader() -> Shader:
	return GwLiftedGround.SHADER


## 그물 말고 더 실을 값.
func dress(_m: ShaderMaterial) -> void:
	pass


## 옥새가 누른 네모 (땅 가운데에서의 px). 없으면 빈 것.
static func sealed(ctx: SkillContext, ground: GwQuakeGround) -> Rect2:
	var stamp := ConquerorSealFx.find(ctx, ground.center) if ctx.player else null
	if stamp == null:
		return Rect2()
	return Rect2(stamp.global_position - ground.center - Vector2.ONE * stamp.size * 0.5, Vector2.ONE * stamp.size)


## 이 칸이 옥새가 누른 네모에 (모서리만 말고) 걸치나.
static func under(shape: PackedVector2Array, seal: Rect2) -> bool:
	if not seal.has_area():
		return false
	for side: Array in [[seal.position, Vector2.LEFT], [seal.position, Vector2.UP], [seal.end, Vector2.RIGHT], [seal.end, Vector2.DOWN]]:
		shape = BrokenGround._cut(shape, side[0], side[1])
		if shape.size() < 3:
			return false
	var area := 0.0
	for i in shape.size():
		area += shape[i].cross(shape[(i + 1) % shape.size()]) * 0.5
	return absf(area) >= NICK


## 둘레를 잘게 나눠 안쪽으로 조금씩 어긋나게 (난수 없음).
static func _outline(p: Piece, jag: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.shape.size():
		var a := p.shape[i]
		var b := p.shape[(i + 1) % p.shape.size()]
		var n := maxi(roundi(a.distance_to(b) / STEP), 1)
		for j in n:
			var v := a.lerp(b, float(j) / n)
			out.append(v + v.direction_to(p.at) * jag * (0.6 + 0.5 * sin(v.x * 1.7 + v.y * 2.3)))
	return out


## 조각들의 그물 (셰이더 머리글과 같은 짜임).
class Sheet extends RefCounted:
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var more := PackedFloat32Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	func add(p: Piece, v: Vector2, off: Vector2, kind: float, inner: float, light: float) -> void:
		pts.append(Vector3(v.x + off.x, v.y + off.y, 0.0))
		uvs.append(v)
		more.append_array([inner, p.fall, light, 0.5 + 0.5 * p.odd])
		cols.append(Color(p.when / LATE, p.high / TOP, kind, p.lift(v)))

	func fan(p: Piece, edge: PackedVector2Array, kind: float, off: Vector2) -> void:
		var hub := pts.size()
		var room := INF
		for i in edge.size():
			var u := edge[i].direction_to(edge[(i + 1) % edge.size()])
			room = minf(room, absf(u.cross(p.at - edge[i])))
		var light := 0.03 - 0.08 * p.way.y  # 이쪽으로 기운 먼 조각은 밝고, 등을 돌린 가까운 조각은 어둡다
		add(p, p.at, off, kind, maxf(room, 16.0), light)
		for i in edge.size():
			add(p, edge[i], off, kind, 0.0, light)
			idx.append_array([hub, hub + 1 + i, hub + 1 + (i + 1) % edge.size()])

	## 이쪽을 보는 변마다 흙 단면 한 장. 윗면 밑으로 TUCK만큼 들어가 시작한다.
	func walls(p: Piece, edge: PackedVector2Array) -> void:
		for i in edge.size():
			var a := edge[i]
			var b := edge[(i + 1) % edge.size()]
			if (a + b).y * 0.5 <= p.at.y:
				continue
			var from := pts.size()
			for v: Vector2 in [a, b]:
				add(p, v + v.direction_to(p.at) * TUCK, Vector2.ZERO, 0.5, 0.0, 0.0)
				add(p, v, Vector2.ZERO, 0.5, 1.0, 0.0)
			idx.append_array([from, from + 1, from + 3, from, from + 3, from + 2])

	## 이 위에 top을 얹은 한 그물. 면은 kept 조각의 것만, 그 차례대로.
	func mesh(top: Sheet, kept: Array) -> ArrayMesh:
		var from := pts.size()
		pts.append_array(top.pts)
		uvs.append_array(top.uvs)
		more.append_array(top.more)
		cols.append_array(top.cols)
		var faces := PackedInt32Array()
		for k in 2:
			for p: Piece in kept:
				for i in range(p.parts[k].x, p.parts[k].y):
					faces.append(idx[i] if k == 0 else from + top.idx[i])
		idx = faces
		return build(TOP)

	func build(room: float) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_CUSTOM0] = more
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = m.get_aabb().grow(room)
		return m
