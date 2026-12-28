class_name SnowRollMesh
extends RefCounted
## 구르는 눈덩이의 모든 것(덩이·눈발·고랑·눈안개·그늘)을 한 그물로 모아 한 번에 그린다 (shaders/snow_roll.gdshader, 35 4군 눈사태).
## 부르는 차례가 곧 아래 → 위. 움직임은 EventSlide가 안다.

enum Kind { CLOD, PLUME, FURROW, MIST, SHADE }

const SHADER := preload("res://shaders/snow_roll.gdshader")
const PLUME_SEGS := 7

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


## 가운데 at, 반지름 r의 네모 (안을 셰이더가 채운다). turn = 돈 바퀴, tilt = 그림을 기울임.
func quad(kind: Kind, at: Vector2, r: Vector2, col: Color, tilt: float = 0.0) -> void:
	if col.a <= 0.0 or r.x < 1.0:
		return
	var n := _pts.size()
	var x := Vector2(r.x, 0.0).rotated(tilt)
	var y := Vector2(0.0, r.y).rotated(tilt)
	_pts.append_array([at - x - y, at + x - y, at + x + y, at - x + y])
	var u := 2.0 * kind
	_uvs.append_array([Vector2(u, 0), Vector2(u + 1.0, 0), Vector2(u + 1.0, 1), Vector2(u, 1)])
	_cols.append_array([col, col, col, col])
	_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func clod(at: Vector2, r: float, turn: float, seed: float, round_k: float, left: float = 1.0, tilt: float = 0.0) -> void:
	quad(Kind.CLOD, at, Vector2(r, r), Color(fposmod(turn, 1.0), seed, round_k, left), tilt)


## 덩이 앞에서 두 갈래로 갈라져 뒤로 말리는 눈발. foot = 땅에 닿은 자리, r = 덩이 반지름, run = 굴러온 px, hard = 세기.
func plume(foot: Vector2, r: float, run: float, seed: float, hard: float) -> void:
	if hard <= 0.02:
		return
	for side: float in [-1.0, 1.0]:
		var n := _pts.size()
		for i in PLUME_SEGS + 1:
			var u := float(i) / PLUME_SEGS
			var a := lerpf(0.5, 1.95, u)  # 앞(아래)에서 옆을 돌아 뒤로
			var way := Vector2(side * sin(a), cos(a))
			var at := foot + Vector2(way.x * r * (0.72 + 0.5 * u), way.y * r * (0.42 + 0.45 * u) - r * 0.2 * u)
			var wide := r * (0.34 + 0.5 * u) * (0.75 + 0.25 * hard)
			var out := (way + Vector2(0.0, -0.35 * u)).normalized()
			_pts.append_array([at, at + out * wide])
			_uvs.append_array([Vector2(2.0 * Kind.PLUME, u), Vector2(2.0 * Kind.PLUME + 1.0, u)])
			var c := Color(fposmod(run / 260.0, 1.0), fposmod(seed + 0.37 * side, 1.0), 0.0, hard)
			_cols.append_array([c, c])
			if i > 0:
				var k := n + i * 2
				_idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])


## 점점 넓어지는 고랑: 점마다 (x, y, 반너비). melt = 이 y 아래는 녹았다 (아래부터 차츰). 색 = (삭은 몫, 씨, 0, 진하기).
func furrow(path: PackedVector3Array, seed: float, melt: float, strength: float) -> void:
	if path.size() < 2 or strength <= 0.0:
		return
	var n := _pts.size()
	var far := 0.0
	for i in path.size():
		var at := Vector2(path[i].x, path[i].y)
		if i > 0:
			far += at.distance_to(Vector2(path[i - 1].x, path[i - 1].y))
		var w := Vector2(path[i].z / 0.74, 0.0)  # 그림의 두둑까지가 셰이더에서 0.7쯤
		_pts.append_array([at - w, at + w])
		_uvs.append_array([Vector2(2.0 * Kind.FURROW, far * 0.01), Vector2(2.0 * Kind.FURROW + 1.0, far * 0.01)])
		var c := Color(clampf((at.y - melt) / 70.0, 0.0, 1.0), seed, 0.0, strength * smoothstep(0.0, 1.5, float(i)))
		_cols.append_array([c, c])
		if i > 0:
			var k := n + i * 2
			_idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])


func flush(node: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(), _idx, _pts, _cols, _uvs)
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
