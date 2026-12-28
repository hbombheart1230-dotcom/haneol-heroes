class_name InkVeil
extends RefCounted
## 화면에 까는 먹 어둠: 끝이 자로 그은 줄로 보이지 않게 안쪽으로 차츰 옅어진다 (12-28 출시 눈 확인).
## 번짐 그림(InkPaint.wash_rect)은 화면만 하게 늘리면 끝이 곧은 줄이 된다 → 꼭짓점 투명도만 있는 그물 한 장 (어느 화면 비율이든 같은 몫).

const N := 40
## 가장자리 어둠이 사라지는 깊이 (화면 폭 · 높이 비율).
const EDGE := Vector2(0.22, 0.16)
## 글 띠의 위·아래에서 옅어지는 몫 (띠 높이 비율).
const BAND := 0.42

static var _frame: ArrayMesh
static var _band: ArrayMesh


## 그물 둘을 미리 만든다 (판 시작 FxWarmup): 필살을 꺾는 바로 그 순간에 만들면 멈칫한다.
static func warm() -> void:
	if _frame == null:
		_frame = _mesh(N, frame_alpha)
		_band = _mesh(1, band_alpha)


## rect의 네 가장자리만 어둡게. 모서리는 두 변이 겹쳐도 더 짙어지지 않는다.
static func frame(c: CanvasItem, rect: Rect2, color: Color) -> void:
	warm()
	_draw(c, _frame, rect, color)


## 가로로 긴 글 띠: 가운데가 짙고 위아래로 옅어진다.
static func band(c: CanvasItem, rect: Rect2, color: Color) -> void:
	warm()
	_draw(c, _band, rect, color)


static func frame_alpha(uv: Vector2) -> float:
	var x := 1.0 - smoothstep(0.0, EDGE.x, minf(uv.x, 1.0 - uv.x))
	var y := 1.0 - smoothstep(0.0, EDGE.y, minf(uv.y, 1.0 - uv.y))
	return minf(sqrt(x * x + y * y), 1.0)


static func band_alpha(uv: Vector2) -> float:
	return smoothstep(0.0, BAND, minf(uv.y, 1.0 - uv.y))


static func _draw(c: CanvasItem, m: ArrayMesh, rect: Rect2, color: Color) -> void:
	c.draw_mesh(m, null, Transform2D(Vector2(rect.size.x, 0), Vector2(0, rect.size.y), rect.position), color)


static func _mesh(cols: int, alpha: Callable) -> ArrayMesh:
	var pts := PackedVector2Array()
	var tint := PackedColorArray()
	var idx := PackedInt32Array()
	for y in N + 1:
		for x in cols + 1:
			var uv := Vector2(float(x) / cols, float(y) / N)
			pts.append(uv)
			tint.append(Color(1, 1, 1, alpha.call(uv)))
			if x < cols and y < N:
				var i := y * (cols + 1) + x
				idx.append_array(PackedInt32Array([i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_COLOR] = tint
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
