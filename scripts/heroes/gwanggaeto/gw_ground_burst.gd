class_name GwGroundBurst
extends Node2D
## 금에서 터져 나오는 흙 (37): 뇌진격 '솟는 바위'의 획. 땅을 드는 기술은 GwLiftedGround (사용자 "땅솟음은 … 지면 들어올리는거 저건 바위 솟음이자나"). 벌어진 금에서 흙과 돌이
## 붓 획처럼 치솟았다가 끝부터 부서져 떨어진다. 색은 그 자리 바닥색 (gw_ground_burst). 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 판정은 부르는 쪽.
## bunch: 적의 발밑에서 다섯 획, 하나만 높고 굵게.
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
	var g := _make(mesh(bunch_strokes(tall, hold, side, VfxRng.i())), fx, at)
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


static func _make(p_mesh: ArrayMesh, fx: Node, at: Vector2) -> GwGroundBurst:
	var g := GwGroundBurst.new()
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	g._mat.set_shader_parameter("gone", GONE)
	g._mat.set_shader_parameter("wood", 1.0 if GroundHitFx.floor_kind() == &"wood" else 0.0)
	if fx and fx.is_inside_tree():
		GwFloorLook.dress(g._mat, fx, at)
	var m := MeshInstance2D.new()
	m.mesh = p_mesh
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다).
static func warm(parent: Node) -> void:
	var g := _make(mesh(bunch_strokes(40.0, 40.0, 1.0, 1)), null, Vector2.ZERO)
	g._t = 0.05
	parent.add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= life:
		queue_free()


## 획들의 그물 (셰이더의 머리글과 같은 짜임).
static func mesh(strokes: Array[Stroke]) -> ArrayMesh:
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
				more.append_array([rnd, 0.0, 0.0, s.bend])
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
