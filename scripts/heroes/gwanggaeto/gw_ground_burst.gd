class_name GwGroundBurst
extends Node2D
## 금에서 터져 나오는 흙 (37, 사용자 "땅 솟아오르는건 아직도 영 이상하다"): 땅은 들어올리지 않는다. 벌어진 금에서 흙과 돌(나무 갑판은 나무 부스러기)이
## 붓 획처럼 치솟았다가 끝부터 부서져 떨어진다. 색은 그 자리 바닥색 (gw_ground_burst). 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 판정은 부르는 쪽.
## bunch = 솟는 바위: 적의 발밑에서 한 다발만 높고 굵게 · along = 짝패 무너지는 땅: 갈라진 땅의 온 금에서 낮게.

const SHADER := preload("res://shaders/gw_ground_burst.gdshader")
const HIGH := 400.0  ## 색에 담는 키 · 너비 · 때의 끝 (셰이더의 HIGH · WIDE · LATE)
const WIDE := 120.0
const LATE := 0.4
const STEPS := 7     ## 획 하나의 마디
const GONE := 0.42   ## 다 부서지는 때 (초)
const SNAP := 0.08   ## 짝패: 뇌진격이 닿고 금이 좁아졌다가 터지는 때
## 솟는 바위의 다발 [뿌리의 옆 몫, 키 몫, 너비 px, 기울기 (라디안, + = 큰 획이 서는 쪽)]: 하나가 높고, 나머지는 저마다 다르다. 뒤엣것부터.
const BUNCH: Array[Array] = [[-0.3, 0.62, 58.0, -0.34], [0.34, 0.74, 64.0, 0.42], [0.06, 1.0, 88.0, 0.1], [-0.52, 0.4, 44.0, -0.72],
	[0.6, 0.46, 46.0, 0.84], [-0.12, 0.5, 52.0, -0.16], [0.3, 0.34, 40.0, 0.6], [-0.4, 0.24, 34.0, -1.05], [0.46, 0.22, 34.0, 1.12]]
const TALL := 1.75   ## 가장 높은 획 = 적의 키의 이만큼
const TUFTS := 30    ## 짝패: 금 위에서 터지는 자리 수 (자리마다 획 둘셋)

var life := GONE + 0.1
var _t := 0.0
var _mat: ShaderMaterial


## 획 하나.
class Stroke extends RefCounted:
	var root: Vector2
	var high: float
	var wide: float
	var tilt: float
	var when := 0.0
	var bend := 0.0
	var crumb := false

	func _init(p_root: Vector2, p_high: float, p_wide: float, p_tilt: float, p_when: float = 0.0, p_bend: float = 0.0, p_crumb: bool = false) -> void:
		root = p_root
		high = p_high
		wide = p_wide
		tilt = p_tilt
		when = p_when
		bend = p_bend
		crumb = p_crumb


## 솟는 바위: 원점 = 발밑, tall = 적의 키, hold = 맞는 자리의 끝, side = 큰 획이 기우는 쪽. 바닥색은 fx의 무대에서 at 자리 것.
static func bunch(tall: float, hold: float, side: float, fx: Node, at: Vector2) -> GwGroundBurst:
	var g := _make(mesh(bunch_strokes(tall, hold, side, VfxRng.i()), false), fx, at)
	return g


static func bunch_strokes(tall: float, hold: float, side: float, seed: int) -> Array[Stroke]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Stroke] = []
	var foot := minf(hold * 0.62, 84.0)
	for b in BUNCH:
		var root := Vector2(float(b[0]) * side * foot, rng.randf_range(-7.0, 7.0) + 9.0 * absf(b[0]))
		out.append(Stroke.new(root, minf(tall * TALL * float(b[1]) * rng.randf_range(0.92, 1.08), HIGH), b[2], float(b[3]) * side + rng.randf_range(-0.08, 0.08),
			rng.randf_range(0.0, 0.02) if float(b[1]) < 1.0 else 0.0, rng.randf_range(0.03, 0.16)))
	for i in 11:
		var tilt := rng.randf_range(-1.0, 1.0)
		out.append(Stroke.new(Vector2(tilt * foot * 0.6, 0.0), rng.randf_range(90.0, 170.0), rng.randf_range(5.0, 12.0), tilt, rng.randf_range(0.01, 0.05), 0.0, true))
	return out


## 짝패 무너지는 땅: ground의 금들이 벌어지고 그 온 금에서 낮게 터진다. at = 뇌진격이 닿은 자리 (세계 좌표). 땅이 이미 걷혔으면 아무 일도 안 한다.
static func along(fx: Node, ground: GwQuakeGround, at: Vector2, plates: Array[BrokenGround.Plate]) -> GwGroundBurst:
	if ground == null:
		return null
	ground.burst(at, BrokenGround.REACH, SNAP, BrokenGround.FALL_AT, BrokenGround.DOWN_AT, fx)
	var g := _make(mesh(field_strokes(ground.reach, at - ground.center, plates, VfxRng.i()), true), fx, ground.center)
	var m := ground.material as ShaderMaterial
	for k: String in ["seed", "loose"]:
		g._mat.set_shader_parameter(k, m.get_shader_parameter(k))
	g.life = SNAP + GONE + 0.15
	ground.get_parent().add_child(g)
	g.z_as_relative = ground.z_as_relative
	g.z_index = ground.z_index
	ground.get_parent().move_child(g, ground.get_index() + 1)
	g.global_position = ground.center
	return g


## 맞는 땅 (갈라진 땅 안, 친 자리에서 REACH 안)에 고르게 흩은 자리마다 획 둘셋: 큰 것 하나에 작은 것이 붙는다. 셰이더가 뿌리를 가장 가까운 금으로 옮긴다.
static func field_strokes(reach: float, from: Vector2, plates: Array[BrokenGround.Plate], seed: int) -> Array[Stroke]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Stroke] = []
	var turn := rng.randf() * TAU
	for i in TUFTS:
		var p := Vector2.from_angle(turn + i * 2.4) * reach * 0.84 * sqrt((i + 0.6) / TUFTS)
		if plates.is_empty() or p.distance_to(from) > BrokenGround.REACH - 25.0:
			continue
		var away := clampf((p - from).x / 220.0, -1.0, 1.0)
		var big := rng.randf_range(0.7, 1.25)
		var n := rng.randi_range(2, 3)
		for j in n:
			var k := 1.0 if j == 0 else rng.randf_range(0.4, 0.68)
			var off := Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-8.0, 8.0)) if j > 0 else Vector2.ZERO
			out.append(Stroke.new(p + off, 82.0 * big * k, 34.0 * big * lerpf(1.0, k, 0.6), away * 0.45 + rng.randf_range(-0.45, 0.45), SNAP + rng.randf_range(0.0, 0.03), rng.randf_range(0.0, 0.2)))
		if i % 2 == 0:
			out.append(Stroke.new(p, rng.randf_range(60.0, 105.0), rng.randf_range(4.0, 9.0), away * 0.5 + rng.randf_range(-0.6, 0.6), SNAP + rng.randf_range(0.0, 0.04), 0.0, true))
	out.sort_custom(func(a: Stroke, b: Stroke) -> bool: return a.root.y < b.root.y)  # 먼 것부터
	return out


static func _make(p_mesh: ArrayMesh, fx: Node, at: Vector2) -> GwGroundBurst:
	var g := GwGroundBurst.new()
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	g._mat.set_shader_parameter("gone", GONE)
	g._mat.set_shader_parameter("wood", 1.0 if GroundHitFx.floor_kind() == &"wood" else 0.0)
	if fx and fx.is_inside_tree():
		BrokenGroundFx._floor(g._mat, fx, at)
	var m := MeshInstance2D.new()
	m.mesh = p_mesh
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다).
static func warm(parent: Node) -> void:
	var g := _make(mesh(bunch_strokes(40.0, 40.0, 1.0, 1), true), null, Vector2.ZERO)
	g._t = 0.05
	parent.add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= life:
		queue_free()


## 획들의 그물 (셰이더의 머리글과 같은 짜임). snap = 뿌리를 그려진 금으로 옮긴다.
static func mesh(strokes: Array[Stroke], snap: bool) -> ArrayMesh:
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var more := PackedFloat32Array()
	var idx := PackedInt32Array()
	var box := AABB()
	for i in strokes.size():
		var s := strokes[i]
		var tone := Color(s.high / HIGH, s.wide / WIDE, s.tilt / PI + 0.5, s.when / LATE)
		var rnd := fposmod(i * 0.618 + s.wide * 0.37, 1.0)
		var steps := 1 if s.crumb else STEPS
		for j in steps + 1:
			for x: float in [-1.0, 1.0]:
				pts.append(Vector3(s.root.x, s.root.y, 0.0))
				uvs.append(Vector2(float(j) / steps, x))
				cols.append(tone)
				more.append_array([rnd, 1.0 if s.crumb else 0.0, 1.0 if snap else 0.0, s.bend])
			if j > 0:
				var n := pts.size() - 4
				idx.append_array([n, n + 1, n + 3, n, n + 3, n + 2])
		var room := Vector3(s.root.x, s.root.y, 0.0)
		box = AABB(room, Vector3.ZERO) if i == 0 else box.expand(room)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_CUSTOM0] = more
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = box.grow(HIGH)  # 뿌리만 담긴 그물이라, 솟은 획이 화면 가에서 잘리지 않게
	return m
