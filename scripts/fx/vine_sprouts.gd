class_name VineSprouts
extends RefCounted
## 덩굴에 돋는 잎과 덩굴손 (코드 붓, PilsalVineView). 잎 = 갈래마다 끝이 번지는 먹빛 포도잎 한 벌을 메시로 한 번 짓고 MultiMesh로 모두 한 번에,
## 밑그림 잎 = 같은 둘레의 숯 선. 덩굴손 = 끝으로 갈수록 꼭 말리는 가는 획.

## 포도잎 둘레 (한쪽: 각도 도, 반지름), 잎맥 (각도, 길이).
const EDGE: Array[Vector2] = [Vector2(0, 1.05), Vector2(9, 0.86), Vector2(17, 0.8), Vector2(27, 0.58), Vector2(38, 0.76), Vector2(50, 0.92), Vector2(60, 0.8), Vector2(72, 0.72),
	Vector2(84, 0.47), Vector2(98, 0.62), Vector2(112, 0.7), Vector2(126, 0.58), Vector2(142, 0.52), Vector2(158, 0.34), Vector2(172, 0.12)]
const VEINS: Array[Vector2] = [Vector2(0, 0.92), Vector2(50, 0.74), Vector2(-50, 0.74), Vector2(112, 0.5), Vector2(-112, 0.5)]
const HEART := Vector2(0.42, 0.0)  ## 잎자루(0,0)에서 잎맥이 모이는 자리
const SCALE := Vector2(0.62, 0.66)
const DEEP := Color(0.02, 0.05, 0.035)
const RIM := Color(0.15, 0.3, 0.13)
const PALE := Color(0.66, 0.74, 0.55, 0.62)
const CHAR := Color(0.08, 0.09, 0.07, 0.62)
const CURL := 11

const CAST := Vector2(5.0, 9.0)  ## 바닥에 누운 줄기의 그늘이 밀리는 쪽 (빛은 왼쪽 위)
const CAST_ALPHA := 0.55

static var _leaf: ArrayMesh
static var _outline: ArrayMesh


static func _at(p: Vector2, side: float) -> Vector2:
	return HEART + Vector2(cos(deg_to_rad(p.x)), sin(deg_to_rad(p.x)) * side) * p.y * SCALE


## 다 돋은 잎 메시 (크기 1, 잎자루가 원점, +x로 뻗음).
static func leaf_mesh() -> ArrayMesh:
	if _leaf == null:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for side: float in [1.0, -1.0]:
			var shade := 0.82 if side > 0.0 else 1.18  # 접힌 결: 한쪽이 짙다
			for i in EDGE.size() - 1:
				var k := pts.size()
				var a := _at(EDGE[i], side)
				var b := _at(EDGE[i + 1], side)
				var mid := DEEP.lerp(RIM, 0.3)
				pts.append_array([HEART, HEART.lerp(a, 0.6), HEART.lerp(b, 0.6), a, b])  # 속은 짙고 가장자리로 번진다
				cols.append_array([_lit(DEEP, shade), _lit(mid, shade), _lit(mid, shade), _lit(RIM, shade), _lit(RIM, shade)])
				idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 4, k + 1, k + 4, k + 2])
		_line(pts, cols, idx, Vector2.ZERO, HEART, 0.05, DEEP)  # 잎자루
		for v in VEINS:
			_line(pts, cols, idx, HEART, _at(Vector2(absf(v.x), v.y), signf(v.x) if v.x != 0.0 else 1.0), 0.026, PALE)
		_leaf = _mesh(pts, cols, idx)
	return _leaf


## 밑그림 잎 (둘레 숯 선).
static func outline_mesh() -> ArrayMesh:
	if _outline == null:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for side: float in [1.0, -1.0]:
			for i in EDGE.size() - 1:
				_line(pts, cols, idx, _at(EDGE[i], side), _at(EDGE[i + 1], side), 0.03 + 0.014 * sin(i * 2.1), CHAR)
		_line(pts, cols, idx, Vector2.ZERO, _at(Vector2(0, 0.7), 1.0), 0.026, CHAR)
		_outline = _mesh(pts, cols, idx)
	return _outline


static func _lit(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


static func _line(pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var n := (b - a).orthogonal().normalized() * w * 0.5
	var k := pts.size()
	pts.append_array([a - n, a + n, b - n * 0.5, b + n * 0.5])
	cols.append_array([c, c, c, c])
	idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])


static func _mesh(pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## 잎 n장을 한 번에 그릴 노드 (부모에 붙임, 처음엔 모두 숨음).
static func leaves(parent: Node2D, mesh: ArrayMesh, n: int) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var node := MultiMeshInstance2D.new()
	node.multimesh = mm
	parent.add_child(node)
	for i in n:
		put(node, i, Vector2.ZERO, Vector2.RIGHT, 0.0, 0.0)
	return node


static func put(node: MultiMeshInstance2D, i: int, at: Vector2, dir: Vector2, px: float, alpha: float) -> void:
	node.multimesh.set_instance_transform_2d(i, Transform2D(dir.angle(), Vector2.ONE * maxf(px, 0.001), 0.0, at))
	node.multimesh.set_instance_color(i, Color(1, 1, 1, alpha))


## 덩굴손 하나: dir로 뻗다 turn(±1) 쪽으로 말린다.
static func tendril(b: BrushRibbons, at: Vector2, dir: Vector2, turn: float, px: float, grow: float, color: Color) -> void:
	if grow <= 0.02:
		return
	var pts := PackedVector2Array([at])
	var wide := PackedFloat32Array([px * 0.12])
	var cols := PackedColorArray([color])
	var a := dir.angle()
	var p := at
	for i in range(1, CURL + 1):
		var u := float(i) / CURL
		if u > grow + 0.09:
			break
		a += turn * (0.03 + 1.05 * u * u)  # 끝으로 갈수록 꼭 말림
		p += Vector2.from_angle(a) * px * (0.29 - 0.19 * u)
		pts.append(p)
		wide.append(px * lerpf(0.12, 0.05, u))
		cols.append(color)
	b.ribbon(pts, wide, cols)


## 바닥에 누운 줄기 밑 그늘: 같은 길을 오른쪽 아래로 민 넓은 띠, 전장 그늘빛 (줄기와 같은 묶음이라 그리기 수 그대로).
static func shade(brush: BrushRibbons, at: PackedVector2Array, wide: PackedFloat32Array, alpha: float) -> void:
	var to := PackedVector2Array()
	var w := PackedFloat32Array()
	var col := PackedColorArray()
	for i in at.size():
		to.append(at[i] + CAST)
		w.append(wide[i] * 1.3)
		col.append(Color(StageLook.shade_now(), CAST_ALPHA * alpha))
	brush.ribbon(to, w, col)


## 두 끝의 붓끝 자국: 한지빛 번짐 위에 먹 한 점, 아직 안 그은 끝만 숨쉰다 — 어디서 시작할지.
static func ends(v: PilsalVineView) -> void:
	if v._t >= v._wake_at or v._end >= 0.0 or v.cells.size() < 2:
		return
	for i: int in [0, v.cells.size() - 1]:
		if v._born[i] < INF:
			continue
		var pulse := 0.9 + 0.12 * sin(v._t * TAU * 1.6)
		var pop := v._back(v._t / 0.25)
		InkPaint.wash(v, v.cells[i], 62.0 * pulse * pop, Color(PilsalVineView.PAPER, 0.8))
		var way := (v.cells[i + 1] - v.cells[i]) if i == 0 else (v.cells[i - 1] - v.cells[i])
		InkPaint.stamp(v, InkPaint.DOT, v.cells[i], way.angle(), Vector2(50.0, 40.0) * pulse * pop, Color(PilsalVineView.WET, 0.95))
		InkPaint.along(v, InkPaint.STROKE, v.cells[i], v.cells[i] + way.normalized() * 74.0 * pop, 24.0, Color(PilsalVineView.WET, 0.85))


## 선에서 떨어져 있으면 가장 가까운 안 찬 마디 위에 화살 (처음엔 가까운 끝).
static func arrow(v: PilsalVineView) -> void:
	var p := v._hero()
	if p == null or v.cells.is_empty() or v._end >= 0.0:
		return
	var best := 0 if v.a.filled == 0 else -1
	if v.a.filled > 0:
		for i in v.cells.size():
			if v._born[i] == INF and (best < 0 or p.global_position.distance_squared_to(v.cells[i]) < p.global_position.distance_squared_to(v.cells[best])):
				best = i
	if best < 0 or p.global_position.distance_to(v.cells[best]) < v.a.data.vine_width * 1.5:
		return
	var m := AnswerMark.DEFAULT
	var pulse := 0.8 + 0.2 * sin(v._t * TAU * 2.6)
	var at := v.cells[best] + Vector2(0, -58.0 - 12.0 * pulse)
	InkPaint.stamp(v._top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow * 1.2, Color(0.02, 0.03, 0.02, 0.8))
	InkPaint.stamp(v._top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow, Color(m.color, pulse))
