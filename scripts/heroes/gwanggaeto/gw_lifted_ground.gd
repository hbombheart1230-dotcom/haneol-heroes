class_name GwLiftedGround
extends Node2D
## 들렸다 내려앉는 땅 (37, 사용자 12-29 "땅솟음은 … 지면 들어올리는거 저건 바위 솟음이자나"): 정복자가 갈라 놓은 금 조각마다 그 자리 바닥 그대로
## 가운데서 바깥으로 차례로 들썩 들린다. 바깥이 높게 기울고, 피해가 지나는 때 가장 높다. 잠깐 버틴 뒤 바깥부터 털썩 내려앉고 금만 남는다.
## 바닥에 놓인 것(불, 단지, 화약통 …)이 있는 자리는 안 들린다 (GroundThings). 큰 판 하나가 아니라 바닥에 그려진 금의 칸 그대로 (GwQuakeCells). 옥새가 누른 땅은 안 들린다. 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 난수 없는 셈.

const SHADER := preload("res://shaders/gw_lifted_ground.gdshader")
const TOP := 120.0   ## 색에 담는 높이의 끝 · 때의 끝 (셰이더의 TOP · LATE)
const LATE := 1.0
const RISE := 0.09   ## 셰이더의 RISE · DROP
const DROP := 0.1
const HIGH := Vector2(36.0, 66.0)  ## 바깥 끝이 들리는 높이 (px, 가운데 → 맞는 끝)
const LEAN := 0.3    ## 조각의 안쪽 끝은 (1 - 2 LEAN)만큼만 들린다
const HOLD := 0.1    ## 물결이 끝까지 간 뒤 버티는 시간 (초)
const FALLING := 0.3 ## 바깥이 앉기 시작해 가운데가 앉기 시작할 때까지 (초)
const FADE := 0.14   ## 앉은 뒤 제 바닥으로 스며드는 시간
const NICK := 1300.0 ## 이보다 작게 (px²) 옥새에 걸친 칸은 들린다 (옥새가 위에 그려진다)
const STEP := 13.0   ## 둘레를 나누는 간격과 어긋나는 깊이 (px)
const JAG := 3.0
const TUCK := 11.0   ## 흙 단면이 윗면 밑으로 들어간 만큼 (px): 뜯긴 가장자리 사이로 흙이 보인다
const CAST := Vector2(4.0, 13.0)  ## 그늘이 앞으로 밀리는 거리 (px)

var life := 0.0
var _t := 0.0
var _mat: ShaderMaterial
var _glow: LightPools.HeroGlow


## 조각 하나.
class Piece extends RefCounted:
	var shape: PackedVector2Array
	var at: Vector2    ## 모든 변이 보이는 가운데 (땅 가운데에서의 px)
	var way: Vector2   ## 바깥쪽
	var size := 1.0
	var high: float
	var when: float    ## 들리기 시작하는 때 (초)
	var fall: float    ## 내려앉기 시작하는 때
	var odd: float     ## -1 ~ 1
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


## 미리 셈하기: 들리는 한 틀에 몰리지 않게 틀마다 step을 몇 번, 끝나면 bake.
class Plan extends RefCounted:
	var pieces: Array[Piece] = []
	var mesh: ArrayMesh
	var reach := 0.0
	var time := 0.0
	var hole := Rect2()
	var _cells: GwQuakeCells
	var _todo: Array[Vector2i] = []
	var _order: Array[Piece] = []  # 아직 안 짠 조각
	var _shade := Sheet.new()  # 그늘은 모든 조각보다 먼저 그린다
	var _body := Sheet.new()
	var _begun := false

	func _init(p_reach: float, p_time: float, seal: Rect2, mark: float) -> void:
		reach = p_reach
		time = p_time
		hole = seal
		_cells = GwQuakeCells.new(mark)

	## 칸 하나를 보거나, 다 봤으면 조각 하나를 짠다. 더 할 것이 없으면 false.
	func step() -> bool:
		if not _begun:
			_begun = true
			_todo = _cells.between(0.0, reach * 0.97)
			return true
		if not _todo.is_empty():
			_look(_todo.pop_back())
			if _todo.is_empty():
				_order = pieces.duplicate()
				_order.sort_custom(func(a: Piece, b: Piece) -> bool: return a.at.y > b.at.y)  # 먼 조각부터 (뒤에서 꺼낸다)
			return true
		if _order.is_empty():
			return false
		var p: Piece = _order.pop_back()
		var from := Vector2i(_shade.idx.size(), _body.idx.size())
		_shade.fan(p, GwLiftedGround._outline(p, 0.0), 0.0, CAST * minf(p.high / HIGH.y, 1.0))
		var edge := GwLiftedGround._outline(p, JAG)
		_body.walls(p, edge)
		_body.fan(p, edge, 1.0, Vector2.ZERO)
		p.parts = [Vector2i(from.x, _shade.idx.size()), Vector2i(from.y, _body.idx.size())]
		return true

	func _look(c: Vector2i) -> void:
		var poly := _cells.cell(c)
		if not RollingGround._free(poly, hole, reach, NICK):
			return
		var mine := {c: poly}
		var shape := GwQuakeCells.outline(mine)
		var hub := GwQuakeCells.hub(shape, 8.0) if shape.size() > 2 else Vector2.INF
		if hub.is_finite():
			pieces.append(_piece(shape, hub))

	func _piece(shape: PackedVector2Array, hub: Vector2) -> Piece:
		var p := Piece.new()
		var far := clampf(hub.length() / reach, 0.0, 1.0)
		p.odd = sin(hub.x * 0.37 + hub.y * 0.61)
		p.shape = shape
		p.at = hub
		p.way = (hub.normalized() if hub.length() > 20.0 else Vector2.UP).rotated(0.35 * sin(hub.x * 0.53 - hub.y * 0.29))
		for v in shape:
			p.size = maxf(p.size, absf((v - hub).dot(p.way)))
		p.high = lerpf(HIGH.x, HIGH.y, far) * (1.0 + 0.24 * p.odd)
		p.when = maxf(time * far - RISE, 0.0)  # 피해가 지나는 때에 가장 높다
		p.fall = time + HOLD + FALLING * (1.0 - far) + 0.03 * p.odd
		return p

	## step이 끝난 뒤 한 그물로 (한 번만). things = 바닥에 놓인 것들 (땅 가운데에서의 px): 덮게 될 조각은 뺀다.
	func bake(things: Array[Rect2] = []) -> void:
		if mesh != null:
			return
		var kept := pieces.filter(func(p: Piece) -> bool: return not p.covers(things))
		if not kept.is_empty():
			mesh = _shade.mesh(_body, kept)


static func ready_for(ctx: SkillContext, ground: GwQuakeGround, time: float) -> Plan:
	return Plan.new(ground.reach, time, RollingGround.sealed(ctx, ground), ground.mark)


## 갈라진 땅(ground)의 조각들을 든다 (ready = 미리 셈한 것). time = 피해가 닿는 끝까지 가는 초.
static func raise(ctx: SkillContext, ground: GwQuakeGround, time: float, ready: Plan = null) -> GwLiftedGround:
	if ground == null:
		return null
	clear(ground)
	var plan := ready if ready else ready_for(ctx, ground, time)
	while plan.step():
		pass
	var home := Transform2D(0.0, -ground.center)
	var area := Rect2(ground.center, Vector2.ZERO).grow(ground.reach + HIGH.y * 1.3)
	var things: Array[Rect2] = []
	for r in GroundThings.in_area(ctx.fx.get_parent(), area):
		things.append(home * r)
	plan.bake(things)
	if plan.mesh == null:
		return null
	var g := _make(plan.mesh)
	g._mat.set_shader_parameter("seed", ground.mark)
	g._mat.set_shader_parameter("reach", ground.reach)
	g._mat.set_shader_parameter("wood", 1.0 if GroundHitFx.floor_kind() == &"wood" else 0.0)
	BrokenGroundFx._floor(g._mat, ctx.fx, ground.center)
	g._lights(ctx.fx, ground)
	g.life = time + HOLD + FALLING + 0.03 + DROP + FADE
	var host := ground.get_parent()
	host.add_child(g)
	g.z_as_relative = ground.z_as_relative
	g.z_index = ground.z_index
	host.move_child(g, ground.get_index() + 1)
	g.global_position = ground.center
	return g


## 바닥 위에 깔린 구역 색 덮개와 빛 웅덩이 (가까운 셋과 영웅 발밑)를 조각에도 싣는다: 둘레와 같은 색이라야 그 땅이 들린 것으로 읽힌다.
func _lights(fx: Node, ground: GwQuakeGround) -> void:
	var m := _mat
	var arena := fx.get_parent().get_node_or_null(^"Arena") as Arena if fx.get_parent() else null
	var wash := arena.get_node_or_null(^"ZoneWash") as ZoneWash if arena else null
	if wash and wash.visible:
		m.set_shader_parameter("wash", Vector4(wash.color.r, wash.color.g, wash.color.b, wash.color.a))
	var lights := arena.lights if arena else null
	if lights == null or not lights.visible:
		return
	var near := []
	for p: Array in lights.pools:
		var at: Vector2 = lights.to_global(p[0]) - ground.center
		if at.length() < ground.reach + float(p[1]):
			near.append([at, p[1], p[2], p[3]])
	near.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).length() - float(a[1]) < (b[0] as Vector2).length() - float(b[1]))
	var pools := PackedVector4Array()
	var colors := PackedVector4Array()
	near.resize(mini(near.size(), 3))
	var none := [Vector2.ZERO, 1.0, Color.TRANSPARENT, 1.0]
	while near.size() < 3:
		near.append(none)
	_glow = lights.hero_glow if lights.hero_glow.visible else null
	near.append([Vector2.ZERO, _glow._rect.size.x * 0.5, _glow._color, _glow._rect.size.y / _glow._rect.size.x] if _glow else none)  # 넷째는 영웅을 따라간다
	for p: Array in near:
		pools.append(Vector4(p[0].x, p[0].y, p[1], p[3]))
		colors.append(Vector4(p[2].r, p[2].g, p[2].b, p[2].a))
	m.set_shader_parameter("pool", pools)
	m.set_shader_parameter("pool_color", colors)


## 그 땅에 앞서 선 것(들린 조각, 터진 획)은 새것에 자리를 내준다.
static func clear(ground: GwQuakeGround) -> void:
	for c in ground.get_parent().get_children():
		if (c is GwLiftedGround or c is GwGroundBurst) and c.global_position.is_equal_approx(ground.center):
			c.queue_free()


static func _make(mesh: ArrayMesh) -> GwLiftedGround:
	var g := GwLiftedGround.new()
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	var m := MeshInstance2D.new()
	m.mesh = mesh
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다).
static func warm(parent: Node) -> void:
	var plan := Plan.new(110.0, 0.1, Rect2(), 0.0)
	while plan.step():
		pass
	plan.bake()
	if plan.mesh == null:
		return
	var g := _make(plan.mesh)
	g.life = 0.3
	g._t = 0.1
	parent.add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if is_instance_valid(_glow):
		_mat.set_shader_parameter("hero_at", _glow.global_position - global_position)
	if _t >= life:
		queue_free()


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

	## 이 위에 top을 얹은 한 그물. 면은 kept 조각의 것만 (먼 조각부터의 차례 그대로).
	func mesh(top: Sheet, kept: Array) -> ArrayMesh:
		var from := pts.size()
		pts.append_array(top.pts)
		uvs.append_array(top.uvs)
		more.append_array(top.more)
		cols.append_array(top.cols)
		var spans := [[], []]
		for p: Piece in kept:
			for k in 2:
				spans[k].append(p.parts[k])
		var faces := PackedInt32Array()
		for k in 2:
			spans[k].sort()
			for span: Vector2i in spans[k]:
				for i in range(span.x, span.y):
					faces.append(idx[i] if k == 0 else from + top.idx[i])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_CUSTOM0] = more
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = faces
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = m.get_aabb().grow(TOP)
		return m
