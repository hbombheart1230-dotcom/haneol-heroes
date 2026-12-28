class_name BrokenGroundFx
extends Node2D
## 짝패 '무너지는 땅'의 그림 (32): 정복자가 갈라 놓은 땅의 큰 판 다섯이 뇌진격을 내려찍는 순간 한 덩어리로 솟았다가 제자리로 꽂힌다.
## 윗면은 그 자리의 무대 바닥 그림, 옆면은 뇌진격의 갈라진 바위 그림 (새 그림 없음). 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 판정은 SynergyBrokenGround.

const SHADER := preload("res://shaders/gw_broken_ground.gdshader")
const ROCK := preload("res://assets/vfx/gw/quake_slam_center.png")
const LIFE := BrokenGround.DOWN_AT + 0.3  ## 다 걷히는 때 (초)
const STEP := 20.0      ## 부서진 가장자리의 이빨 사이 (px)
const JAG := 6.5       ## 이빨 깊이
const CAST := Vector2(10.0, 24.0)  ## 이어 솟는 땅의 그늘이 판 앞으로 밀려 떨어지는 거리 (px)
const ROUGH := Vector2(13.0, 7.8)  ## 이어 솟는 땅은 더 잘게, 더 깊이 부서진다 (이빨 사이, 깊이): 칸이 작아 곧은 변이 상자로 보였다
const CLOSE := 3.0     ## 세로로 맞닿은 변을 이만큼 붙인다 (px)
const BEND := 15.0     ## 두 판이 세로로 길게 맞닿은 변(seams)이 좌우로 꺾이는 가장 큰 폭 (px): 자로 그은 세로줄로 서지 않게
const BEND_FROM := 70.0  ## 이보다 길게 맞닿은 변만
const UNDER: Array[float] = [0.07, 0.19, 0.3]  ## 파이는 몫 (위 → 밑동)
const EAT := 5.0        ## 파인 자리마다 어긋나는 거리 (px)
const TOP := 240.0     ## 색에 담는 높이의 끝 (셰이더의 TOP)

const GRADE: Array[StringName] = [&"detail_tex", &"detail_strength", &"map_px", &"detail_px", &"value_mult", &"saturation", &"contrast", &"pivot", &"shadow_tint", &"light_tint", &"tint_mix", &"tint_split"]

var plates: Array[BrokenGround.Plate] = []
var life := LIFE  ## 다 걷히는 때 (번지는 땅은 줄마다 따로 눕는다, RollingGround)
var _t := 0.0
var _mat: ShaderMaterial


## p_mesh = 미리 짜 둔 그물 (RollingGround.bake).
static func spawn(fx: Node, at: Vector2, p_plates: Array[BrokenGround.Plate], p_mesh: ArrayMesh = null) -> BrokenGroundFx:
	if fx == null or not fx.is_inside_tree():
		return null
	var decals := GwQuakeGround._decals()
	var host: Node = decals.get_parent() if decals else fx
	var g := _make(p_plates, p_mesh)
	_floor(g._mat, fx, at)
	host.add_child(g)
	if decals:
		g.z_as_relative = decals.z_as_relative
		g.z_index = decals.z_index
		host.move_child(g, decals.get_index())  # 갈라진 땅 다음, 도장보다 먼저
	g.global_position = at
	return g


## 땅판 대신 솟는 바위의 그물 (RisingRockMesh): 같은 셰이더, 같은 먹결.
static func stone(p_mesh: ArrayMesh, fx: Node, at: Vector2) -> BrokenGroundFx:
	var g := _make([], p_mesh)
	g._mat.set_shader_parameter("stone", 1.0)
	if fx and fx.is_inside_tree():
		_floor(g._mat, fx, at)
	return g


## 솟고 떨어지는 때를 바꾼다 (up_time · fall_at · down_time · own_hold · own_late).
func set_time(key: StringName, sec: float) -> void:
	_mat.set_shader_parameter(key, sec)


static func _make(p_plates: Array[BrokenGround.Plate], p_mesh: ArrayMesh = null) -> BrokenGroundFx:
	var g := BrokenGroundFx.new()
	g.plates = p_plates
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	g._mat.set_shader_parameter("seed", VfxRng.f())
	for k: Array in [["up_time", BrokenGround.RISE], ["fall_at", BrokenGround.FALL_AT], ["down_time", BrokenGround.DROP], ["rock_tex", ROCK]]:
		g._mat.set_shader_parameter(k[0], k[1])
	var m := MeshInstance2D.new()
	m.mesh = p_mesh if p_mesh else mesh(p_plates)
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다): 같은 그물 짜임으로 셰이더를 미리 짠다.
static func warm(parent: Node) -> void:
	var g := _make(BrokenGround.plan(60.0, Vector2.ZERO))
	g._t = 0.1
	parent.add_child(g)


## 무대 바닥 그림과 그 색 보정을 판에 싣는다 (Arena.MapLayer와 같은 자리·같은 값). 지도가 없으면 바닥 색만.
static func _floor(m: ShaderMaterial, fx: Node, at: Vector2) -> void:
	var arena := fx.get_parent().get_node_or_null(^"Arena") as Arena
	if arena == null:
		m.set_shader_parameter("floor_tint", Color(0.58, 0.4, 0.17))
		return
	if not arena.has_map():
		m.set_shader_parameter("floor_tint", arena.theme.floor_base if arena.theme else Ink.PAPER)
		return
	var map := arena.map
	var size := Vector2.ONE * map.tile_px if map.tile_px > 0.0 else map.rect.size
	if map.tile_px > 0.0:
		size.y *= float(map.texture.get_height()) / maxf(map.texture.get_width(), 1.0)
	m.set_shader_parameter("has_floor", true)
	m.set_shader_parameter("floor_tex", map.texture)
	m.set_shader_parameter("floor_tint", map.tint)
	m.set_shader_parameter("floor_at", (map.to_local(at) - map.rect.position) / size)
	m.set_shader_parameter("floor_step", Vector2.ONE / size)
	var edge := arena.edge
	if edge and edge.visible and edge.texture:  # 바닥 위 어둠 한 겹: 빠지면 판만 허옇게 뜬다
		m.set_shader_parameter("over_tex", edge.texture)
		m.set_shader_parameter("over", edge.modulate.a)
		m.set_shader_parameter("over_at", (edge.to_local(at) - edge.rect.position) / edge.rect.size)
		m.set_shader_parameter("over_step", Vector2.ONE / edge.rect.size)
	var grade := map.material as ShaderMaterial
	if grade:
		m.set_shader_parameter("graded", true)
		for k: StringName in GRADE:
			var v: Variant = grade.get_shader_parameter(k)
			if v != null:
				m.set_shader_parameter(k, v)


## 부서진 가장자리: 변을 잘게 나눠 저마다 어긋나게 (그림만, 판정은 plan의 판 그대로).
static func _ragged(shape: PackedVector2Array, mid: Vector2, rng: RandomNumberGenerator, bent: Array[Vector3] = [], phase: float = 0.0, teeth: Vector2 = Vector2(STEP, JAG)) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var n := maxi(roundi(a.distance_to(b) / teeth.x), 1)
		var side := absf((b - a).x) < 0.4 * a.distance_to(b)  # 세로로 맞닿은 변: 틈이 넓으면 무대의 밝은 바닥이 막대처럼 비친다 → 가는 금으로
		for j in n:
			var p := a.lerp(b, (j + (rng.randf_range(-0.3, 0.3) if j > 0 else 0.0)) / n)
			if not bent.is_empty() and bent[i].x > 0.0:
				p.x += bend(p.y, bent[i], phase)
			out.append(p + p.direction_to(mid) * (rng.randf_range(-0.35, 0.4 if side and teeth.y == JAG else 1.0) * teeth.y - (CLOSE if side else 0.0)))
	return out


## 판마다 변마다 (꺾이는 폭, 위 끝, 아래 끝): 두 판이 세로로 길게 맞닿은 변만, 두 판에 같은 값 (나머지는 0). 바깥 변과 번지는 땅의 칸은 안 꺾인다.
## 판 가운데서 비스듬히 보이는 변일수록 덜 꺾는다: 많이 꺾으면 가운데서 펼친 그물이 접힌다.
static func seams(p_plates: Array[BrokenGround.Plate]) -> Array:
	var out := []
	for p in p_plates:
		var none: Array[Vector3] = []
		none.resize(p.shape.size())
		out.append(none)
	for i in p_plates.size():
		var p := p_plates[i]
		for e in p.shape.size() if p.crumbs == 0 else 0:
			var a := p.shape[e]
			var b := p.shape[(e + 1) % p.shape.size()]
			var u := a.direction_to(b)
			if a.distance_to(b) < BEND_FROM or absf(u.x) >= 0.4:
				continue
			for j in range(i + 1, p_plates.size()):
				var o := p_plates[j]
				for f in o.shape.size():
					var c := o.shape[f]
					var d := o.shape[(f + 1) % o.shape.size()]
					if absf(u.cross(c.direction_to(d))) > 0.02 or absf(absf(u.cross(c - a)) - BrokenGround.GAP * 2.0) > 1.0:
						continue
					var top := maxf(minf(a.y, b.y), minf(c.y, d.y))
					var low := minf(maxf(a.y, b.y), maxf(c.y, d.y))
					if low - top < BEND_FROM:
						continue
					var k := 1.0
					for mid: Vector2 in [p.at, o.at]:
						k = minf(k, absf(u.cross(mid - a)) / maxf(maxf(absf(top - mid.y), absf(low - mid.y)), 1.0))
					out[i][e] = Vector3(BEND * k, top, low)
					out[j][f] = out[i][e]
	return out


## 맞닿은 변 s가 이 높이에서 옆으로 꺾이는 px: 자리만 보고 정하니 맞닿은 두 판이 같다. 두 끝에서는 0.
static func bend(y: float, s: Vector3, phase: float) -> float:
	return s.x * (0.62 * sin(y * 0.062 + phase) + 0.38 * sin(y * 0.1 + phase * 2.3)) * smoothstep(0.0, 30.0, minf(y - s.y, s.z - y))


## 이어 솟는 땅: 판이 들린 자리와 그 앞에 떨어지는 그늘 (땅에 붙어 있고, 판과 함께 걷힌다). 모든 판보다 먼저 그린다.
static func _shade(p: BrokenGround.Plate, shape: PackedVector2Array, high: float, pts: PackedVector3Array, uvs: PackedVector2Array, more: PackedFloat32Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var hub := pts.size()
	for i in shape.size() + 1:
		var v := shape[i - 1] if i > 0 else p.at
		v = p.at + (v - p.at) * 1.16 + CAST * minf(p.high / 150.0, 1.0)
		pts.append(Vector3(v.x, v.y, 0.0))
		uvs.append(v)
		more.append_array([0.0 if i > 0 else 1.0, -1.0])
		cols.append(Color(p.when, high, 1.0, 0.0))
		if i > 0:
			idx.append_array([hub, hub + i, hub + 1 + i % shape.size()])


## 옆면에서 부스러져 떨어지는 흙덩이 (번지는 땅): COLOR = (떨어지기 시작하는 때, 높이, 0, 떨어지는 데), CUSTOM0 = (위에서 아래로, 옆으로 튀는 쪽).
static func _crumble(p: BrokenGround.Plate, shape: PackedVector2Array, high: float, rng: RandomNumberGenerator, pts: PackedVector3Array, uvs: PackedVector2Array, more: PackedFloat32Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var low: Array[Vector2] = []
	for v in shape:
		if v.y > p.at.y + 10.0:
			low.append(v)
	for k in p.crumbs if low.size() > 2 else 0:
		var at := low[mini(int((k + rng.randf()) / p.crumbs * low.size()), low.size() - 1)] + Vector2(0, 4)
		var tone := Color(p.when + rng.randf_range(0.04, 0.12), high, 0.0, p.tilt(at) * rng.randf_range(0.5, 0.85))
		var side := rng.randf_range(-1.0, 1.0)
		var big := rng.randf_range(5.0, 9.0)
		var turn := rng.randf() * TAU  # 덩이마다 납작하고 비스듬하다: 고른 여섯모는 돌멩이 도장으로 보였다
		var from := pts.size()
		for i in 6:
			var v := (Vector2.from_angle(TAU * i / 6.0) * big * rng.randf_range(0.6, 1.1) * Vector2(1.25, 0.6)).rotated(turn)
			pts.append(Vector3(at.x + v.x, at.y + v.y, 0.0))
			uvs.append(at + v)
			more.append_array([clampf(0.42 + v.y / big * 0.4, 0.0, 0.84), side])
			cols.append(tone)
			if i > 1:
				idx.append_array([from, from + i - 1, from + i])


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= life:
		queue_free()


## 판들의 그물. COLOR = (솟는 때, 높이, 갈래: 0.5 옆면 · 1 윗면, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (가장자리에서 얼마나 안쪽, 판 번호).
static func mesh(p_plates: Array[BrokenGround.Plate]) -> ArrayMesh:
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var more := PackedFloat32Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = VfxRng.i()
	var phase := rng.randf() * TAU
	var bent := seams(p_plates)
	var order := p_plates.duplicate()
	order.sort_custom(func(x: BrokenGround.Plate, y: BrokenGround.Plate) -> bool: return x.at.y < y.at.y)  # 먼 판부터 그린다
	for p: BrokenGround.Plate in order:
		if p.crumbs > 0 and p.shape.size() > 2:
			_shade(p, p.shape, p.high / TOP, pts, uvs, more, cols, idx)
	for p: BrokenGround.Plate in order:
		if p.shape.size() < 3:
			continue
		var high := p.high / TOP
		var id := float(p_plates.find(p))
		var shape := _ragged(p.shape, p.at, rng, bent[p_plates.find(p)], phase, ROUGH if p.crumbs > 0 else Vector2(STEP, JAG))
		var lifts := PackedFloat32Array()  # 밀고 온 쪽이 더 높이 들린다
		for v in shape:
			lifts.append(p.tilt(v))
		var eaten := PackedVector2Array()  # 번지는 땅: 옆면이 밑으로 갈수록 들쭉날쭉 파인다 (곧게 올리면 판의 양 끝이 자로 자른 세로줄로 섰다, 메인 12-28)
		for v in shape if p.crumbs > 0 else PackedVector2Array():
			for k in UNDER:
				eaten.append(Vector2((p.at.x - v.x) * k + rng.randf_range(-EAT, EAT), (p.at.y - v.y) * k * 0.3))
		var tone := func(kind: float, lift: float) -> Color: return Color(p.when, high, kind, lift)
		for kind: float in [0.5, 1.0]:
			if kind == 0.5:
				for i in shape.size():
					var j := (i + 1) % shape.size()
					var a := shape[i]
					var b := shape[j]
					var n := (b - a).orthogonal()
					if n.dot((a + b) * 0.5 - p.at) < 0.0:
						n = -n
					var run := (shape[(j + 1) % shape.size()] - shape[i - 1]).orthogonal()  # 이빨 하나가 아니라 그 변이 보는 쪽
					if run.dot((a + b) * 0.5 - p.at) < 0.0:
						run = -run
					if n.y <= 0.0 or run.y <= 0.4 * run.length():
						continue  # 뒤쪽 옆면은 안 보이고, 거의 세로로 선 옆면은 검은 말뚝처럼 서서 뺀다
					var at := pts.size()
					var lean := n.normalized().x
					var steps := UNDER.size() if p.crumbs > 0 else 1
					for f in steps + 1:
						var down := float(f) / steps
						for q: int in [i, j]:
							var v := shape[q] + (eaten[q * steps + f - 1] if p.crumbs > 0 and f > 0 else Vector2.ZERO)
							pts.append(Vector3(v.x, v.y, 0.0))
							uvs.append(v)
							more.append_array([down, lean])
							cols.append(tone.call(kind, lifts[q] * (1.0 - down)))
						if f > 0:
							var o := at + f * 2
							idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])
				continue
			var hub := pts.size()
			pts.append(Vector3(p.at.x, p.at.y, 0.0))
			uvs.append(p.at)
			more.append_array([1.0, id])
			cols.append(tone.call(kind, p.tilt(p.at)))
			for i in shape.size():
				pts.append(Vector3(shape[i].x, shape[i].y, 0.0))
				uvs.append(shape[i])
				more.append_array([0.0, id])
				cols.append(tone.call(kind, lifts[i]))
				idx.append_array([hub, hub + 1 + i, hub + 1 + (i + 1) % shape.size()])
		_crumble(p, shape, high, rng, pts, uvs, more, cols, idx)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_CUSTOM0] = more
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
