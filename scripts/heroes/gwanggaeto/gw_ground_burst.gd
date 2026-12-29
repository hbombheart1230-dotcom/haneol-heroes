class_name GwGroundBurst
extends Node2D
## 금에서 터져 나오는 흙 (37, 사용자 "땅 솟아오르는건 아직도 영 이상하다"): 땅은 들어올리지 않는다. 벌어진 금에서 흙과 돌이
## 붓 획처럼 치솟았다가 끝부터 부서져 떨어진다. 색은 그 자리 바닥색 (gw_ground_burst). 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 판정은 부르는 쪽.
## bunch = 솟는 바위: 적의 발밑에서 다섯 획, 하나만 높고 굵게 · along = 짝패 무너지는 땅: 판정의 판마다 두 획씩, 그 판이 때리는 때에 낮게, 마지막 박자의 큰 획 둘만 적의 머리 위로.
## rolling = 번지는 땅: 피해가 지나는 때에 안에서 밖으로 두 줄, 바깥 줄이 높다.
## 획은 셀 수 있을 만큼만 (메인 12-29 "디테일"): 금 · 옥새 · 먼지의 모습과 양은 그대로 둔다.

const SHADER := preload("res://shaders/gw_ground_burst.gdshader")
const HIGH := 400.0  ## 색에 담는 키 · 너비 · 때의 끝 (셰이더의 HIGH · WIDE · LATE)
const WIDE := 130.0
const LATE := 0.8
const STEPS := 7     ## 획 하나의 마디
const GONE := 0.48   ## 다 부서지는 때 (초)
## 솟는 바위의 다발 [뿌리의 옆 몫, 키 몫, 너비 px, 기울기 (라디안, + = 큰 획이 서는 쪽)]: 하나가 높고, 나머지는 저마다 다르다. 뒤엣것부터.
const BUNCH: Array[Array] = [[0.0, 0.62, 104.0, -0.04], [-0.5, 0.72, 96.0, -0.46], [0.42, 1.0, 122.0, 0.36], [-1.0, 0.34, 66.0, -1.0],
	[1.0, 0.44, 78.0, 0.92]]
const TALL := 1.75   ## 가장 높은 획 = 적의 키의 이만큼
const EACH := 2      ## 짝패: 판 하나에 획 수 (판 다섯)
const LOW := 150.0   ## 짝패: 획의 키와 너비 (px)
const BROAD := 80.0
const BEAT_SIZE: Array[float] = [0.8, 0.95, 1.15]  ## 박자마다 커진다 (판정의 판과 같은 차례)
const LAST := Vector2(330.0, 118.0)  ## 마지막 박자의 두 판: 큰 획 하나씩만 적의 머리 위로 (키, 너비 px)
const ROWS: Array[Vector4] = [Vector4(4.0, 0.6, 170.0, 88.0), Vector4(7.0, 0.86, 235.0, 104.0)]  ## 번지는 땅의 두 줄 (획 수, 닿는 끝의 몫, 키, 너비 px): 모두 열하나
const SEAL_ROOM := 36.0  ## 번지는 땅: 옥새에서 이만큼 (px) 떨어져 터진다 (셰이더가 뿌리를 금으로 옮기는 몫까지)
const LEAD := 0.05   ## 피해보다 이만큼 (초) 먼저 터져, 맞는 순간 거의 다 솟아 있다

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

	func _init(p_root: Vector2, p_high: float, p_wide: float, p_tilt: float, p_when: float = 0.0, p_bend: float = 0.0) -> void:
		root = p_root
		high = p_high
		wide = p_wide
		tilt = p_tilt
		when = p_when
		bend = p_bend


## 솟는 바위: 원점 = 발밑, tall = 적의 키, hold = 맞는 자리의 끝, side = 큰 획이 기우는 쪽. 바닥색은 fx의 무대에서 at 자리 것.
static func bunch(tall: float, hold: float, side: float, fx: Node, at: Vector2) -> GwGroundBurst:
	var g := _make(mesh(bunch_strokes(tall, hold, side, VfxRng.i()), false), fx, at)
	return g


static func bunch_strokes(tall: float, hold: float, side: float, seed: int) -> Array[Stroke]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Stroke] = []
	var foot := minf(hold * 0.72, 92.0)
	for b in BUNCH:
		var root := Vector2(float(b[0]) * side * foot, rng.randf_range(-7.0, 7.0) + 9.0 * absf(b[0]))
		out.append(Stroke.new(root, minf(tall * TALL * float(b[1]) * rng.randf_range(0.92, 1.08), HIGH), b[2], float(b[3]) * side + rng.randf_range(-0.08, 0.08),
			rng.randf_range(0.0, 0.02) if float(b[1]) < 1.0 else 0.0, rng.randf_range(0.05, 0.3)))
	return out


## 짝패 무너지는 땅: ground의 금에서 낮게 터진다. at = 뇌진격이 닿은 자리 (세계 좌표). 땅이 이미 걷혔으면 아무 일도 안 한다.
static func along(fx: Node, ground: GwQuakeGround, at: Vector2, plates: Array[BrokenGround.Plate]) -> GwGroundBurst:
	if ground == null:
		return null
	return _on(ground, fx, field_strokes(ground.reach, at - ground.center, plates, VfxRng.i()), BrokenGround.WAVE)


## 번지는 땅: ground의 금에서 안에서 밖으로 한 줄씩. time = 피해가 닿는 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 거기서는 안 터진다.
static func rolling(fx: Node, ground: GwQuakeGround, time: float, seal: Rect2) -> GwGroundBurst:
	return _on(ground, fx, row_strokes(ground.reach, time, seal, VfxRng.i()), time) if ground else null


static func row_strokes(reach: float, time: float, seal: Rect2, seed: int) -> Array[Stroke]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Stroke] = []
	var turn := rng.randf() * TAU
	for row in ROWS:
		for i in int(row.x):
			var way := Vector2.from_angle(turn + TAU * (i + rng.randf_range(-0.22, 0.22)) / row.x)
			var far := reach * row.y * rng.randf_range(0.94, 1.04)
			while seal.grow(SEAL_ROOM).has_point(way * far) and far < reach * 0.92:
				far += 8.0
			var big := rng.randf_range(0.82, 1.08)
			var s := Stroke.new(way * far, row.z * big, row.w * big, way.x * 0.5 + rng.randf_range(-0.12, 0.12), maxf(time * far / reach - LEAD, 0.0), rng.randf_range(0.0, 0.2))
			out.append(_inside(s, reach))
		turn += 0.5
	out.sort_custom(func(a: Stroke, b: Stroke) -> bool: return a.root.y < b.root.y)  # 먼 것부터
	return out


## 갈라진 땅 위, 그 땅의 금에 뿌리를 두고. late = 마지막 획이 나오는 때 (초).
static func _on(ground: GwQuakeGround, fx: Node, strokes: Array[Stroke], late: float) -> GwGroundBurst:
	for c in ground.get_parent().get_children():  # 앞 물결의 획은 새 획에 자리를 내준다: 늘 셀 수 있을 만큼
		if c is GwGroundBurst and c.global_position.is_equal_approx(ground.center):
			c.queue_free()
	var g := _make(mesh(strokes, true), fx, ground.center)
	var m := ground.material as ShaderMaterial
	for k: String in ["seed", "loose"]:
		g._mat.set_shader_parameter(k, m.get_shader_parameter(k))
	g.life = late + GONE + 0.1
	ground.get_parent().add_child(g)
	g.z_as_relative = ground.z_as_relative
	g.z_index = ground.z_index
	ground.get_parent().move_child(g, ground.get_index() + 1)
	g.global_position = ground.center
	return g


## 판마다 EACH 획: 판의 가운데 양옆, 그 판이 때리는 때에. 갈라진 땅 안이고 친 자리에서 REACH 안. 셰이더가 뿌리를 가장 가까운 금으로 옮긴다.
static func field_strokes(reach: float, from: Vector2, plates: Array[BrokenGround.Plate], seed: int) -> Array[Stroke]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Stroke] = []
	for plate in plates:
		for i in EACH:
			var off := plate.way.orthogonal() * (1.0 if i == 0 else -1.0) * plate.size * rng.randf_range(0.4, 0.6) + plate.way * plate.size * rng.randf_range(-0.4, 0.4)
			var p := plate.at
			for k: float in [1.0, 0.6, 0.3]:
				var there := plate.at + off * k
				if there.length() < reach * 0.84 and there.distance_to(from) < BrokenGround.REACH - 30.0 and BrokenGround.owner(plates, there) == plate:
					p = there
					break
			var big := BEAT_SIZE[plate.beat] * (1.0 if i == 0 else 0.72) * rng.randf_range(0.92, 1.05)
			var away := clampf((p - from).x / 220.0, -1.0, 1.0)
			var tall := plate.last and i == 0
			var body := LAST * rng.randf_range(0.95, 1.05) if tall else Vector2(LOW, BROAD) * big
			var s := Stroke.new(p, body.x, body.y, away * (0.35 if tall else 0.5) + rng.randf_range(-0.35, 0.35) * (0.4 if tall else 1.0), plate.when, rng.randf_range(0.0, 0.2))
			out.append(_inside(s, reach))
	out.sort_custom(func(a: Stroke, b: Stroke) -> bool: return a.root.y < b.root.y)  # 먼 것부터
	return out


## 획이 맞는 땅 밖으로 눕지 않게 세운다: 끝의 가로 자리까지 reach 안 (맞지 않는 적의 몸 뒤에서 흙이 솟지 않는다).
static func _inside(s: Stroke, reach: float) -> Stroke:
	var room := sqrt(maxf(reach * reach - s.root.y * s.root.y, 0.0)) - s.root.x * signf(s.tilt) - s.wide * 0.4
	var lean := clampf(room / s.high, 0.0, 1.0)
	s.bend = minf(s.bend, lean * 0.4)
	s.tilt = signf(s.tilt) * minf(absf(s.tilt), asin(lean - s.bend))
	return s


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
		for j in STEPS + 1:
			for x: float in [-1.0, 1.0]:
				pts.append(Vector3(s.root.x, s.root.y, 0.0))
				uvs.append(Vector2(float(j) / STEPS, x))
				cols.append(tone)
				more.append_array([rnd, 0.0, 1.0 if snap else 0.0, s.bend])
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
