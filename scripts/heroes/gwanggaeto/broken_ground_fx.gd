class_name BrokenGroundFx
extends Node2D
## 짝패 '무너지는 땅'의 그림 (32): 정복자가 갈라 놓은 땅의 큰 판들이 뇌진격이 닿은 데서부터 물결처럼 솟구쳤다가 제자리로 무너져 내린다.
## 윗면은 그 자리의 무대 바닥 그림 그대로다 (새 그림 없음).
## 그물 하나 (판마다 구덩이 · 보이는 옆면 · 윗면)와 gw_broken_ground 셰이더, 마지막 판에서 흙먼지 한 번. 모두 몸 아래 층. 그림뿐, 판정은 SynergyBrokenGround.

const SHADER := preload("res://shaders/gw_broken_ground.gdshader")
const LIFE := 1.15     ## 첫 판이 솟은 뒤 다 걷히는 때 (초)
const UP := 0.21       ## 판 하나가 솟아 버티는 동안 (초, 셰이더의 up_time + stand)
const HIGH := 50.0     ## 첫 판이 솟는 높이 (px), 뒤로 갈수록 커진다
const HIGH_END := 76.0
const HIGH_LAST := 124.0
const STEP := 20.0      ## 부서진 가장자리의 이빨 사이 (px)
const JAG := 6.5       ## 이빨 깊이
const TOP := 200.0     ## 색에 담는 높이의 끝

const GRADE: Array[StringName] = [&"detail_tex", &"detail_strength", &"map_px", &"detail_px", &"value_mult", &"saturation", &"contrast", &"pivot", &"shadow_tint", &"light_tint", &"tint_mix", &"tint_split"]

var plates: Array[BrokenGround.Plate] = []
var _t := 0.0
var _mat: ShaderMaterial
var _dusted := false


static func spawn(fx: Node, at: Vector2, p_plates: Array[BrokenGround.Plate], from: Vector2) -> BrokenGroundFx:
	if fx == null or not fx.is_inside_tree():
		return null
	var decals := GwQuakeGround._decals()
	var host: Node = decals.get_parent() if decals else fx
	var g := _make(p_plates, from)
	_floor(g._mat, fx, at)
	host.add_child(g)
	if decals:
		g.z_as_relative = decals.z_as_relative
		g.z_index = decals.z_index
		host.move_child(g, decals.get_index())  # 갈라진 땅 다음, 도장보다 먼저
	g.global_position = at
	return g


static func _make(p_plates: Array[BrokenGround.Plate], from: Vector2) -> BrokenGroundFx:
	var g := BrokenGroundFx.new()
	g.plates = p_plates
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	g._mat.set_shader_parameter("seed", VfxRng.f())
	var m := MeshInstance2D.new()
	m.mesh = mesh(p_plates, from)
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다): 같은 그물 짜임으로 셰이더를 미리 짠다.
static func warm(parent: Node) -> void:
	var g := _make(BrokenGround.plan(40.0, Vector2.ZERO), Vector2.ZERO)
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
static func _ragged(shape: PackedVector2Array, mid: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var n := maxi(roundi(a.distance_to(b) / STEP), 1)
		for j in n:
			var p := a.lerp(b, (j + (rng.randf_range(-0.3, 0.3) if j > 0 else 0.0)) / n)
			out.append(p + p.direction_to(mid) * rng.randf_range(-0.35, 1.0) * JAG)
	return out


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	var last: BrokenGround.Plate = plates[plates.find_custom(func(p: BrokenGround.Plate) -> bool: return p.last)] if not _dusted else null
	if not _dusted and _t >= last.when + 0.05:
		_dusted = true
		var dust := GroundDust.new()
		add_child(dust)
		for i in 4:
			var out := Vector2.from_angle((0.0 if i % 2 == 0 else PI) + VfxRng.range_f(-0.4, 0.4))
			dust.pop(last.at + out * 60.0, out, 46.0)
	if _t >= LIFE:
		queue_free()


## 판들의 그물. COLOR = (솟는 때, 높이, 갈래: 0 구덩이 · 0.5 옆면 · 1 윗면, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (가장자리에서 얼마나 안쪽, 판 번호).
static func mesh(p_plates: Array[BrokenGround.Plate], from: Vector2) -> ArrayMesh:
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var more := PackedFloat32Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = VfxRng.i()
	var order := p_plates.duplicate()
	order.sort_custom(func(x: BrokenGround.Plate, y: BrokenGround.Plate) -> bool: return x.at.y < y.at.y)  # 먼 판부터 그린다
	for p: BrokenGround.Plate in order:
		if not p.on or p.shape.size() < 3:
			continue
		var k := p.when / BrokenGround.WAVE
		var high := (HIGH_LAST if p.last else lerpf(HIGH, HIGH_END, k)) / TOP
		var id := float(p_plates.find(p))
		var way := from.direction_to(p.at)
		var shape := _ragged(p.shape, p.at, rng)
		var size := 1.0
		for v in shape:
			size = maxf(size, absf((v - p.at).dot(way)))
		var lifts := PackedFloat32Array()  # 밀고 온 쪽이 더 높이 들린다
		for v in shape:
			lifts.append(clampf(0.62 - 0.38 * (v - p.at).dot(way) / size, 0.24, 1.0))
		var tone := func(kind: float, lift: float) -> Color: return Color(p.when, high, kind, lift)
		for kind: float in [0.0, 0.5, 1.0]:
			if kind == 0.5:
				for i in shape.size():
					var j := (i + 1) % shape.size()
					var a := shape[i]
					var b := shape[j]
					var n := (b - a).orthogonal()
					if n.dot((a + b) * 0.5 - p.at) < 0.0:
						n = -n
					if n.y <= 0.0:
						continue  # 뒤쪽 옆면은 안 보인다
					var at := pts.size()
					var lean := n.normalized().x
					for q: Array in [[a, lifts[i], 0.0], [b, lifts[j], 0.0], [b, 0.0, 1.0], [a, 0.0, 1.0]]:
						pts.append(Vector3(q[0].x, q[0].y, 0.0))
						uvs.append(q[0])
						more.append_array([q[2], lean])
						cols.append(tone.call(kind, q[1]))
					idx.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
				continue
			var hub := pts.size()
			pts.append(Vector3(p.at.x, p.at.y, 0.0))
			uvs.append(p.at)
			more.append_array([1.0, id])
			cols.append(tone.call(kind, 0.62 * kind))
			for i in shape.size():
				pts.append(Vector3(shape[i].x, shape[i].y, 0.0))
				uvs.append(shape[i])
				more.append_array([0.0, id])
				cols.append(tone.call(kind, lifts[i] * kind))
				idx.append_array([hub, hub + 1 + i, hub + 1 + (i + 1) % shape.size()])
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
