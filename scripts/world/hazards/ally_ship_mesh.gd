class_name AllyShipMesh
extends RefCounted
## 판옥선 여러 척을 그리기 한 번으로 (33, 한산·명량·노량): 배마다 그물 하나 — 돛은 위로 갈수록 바람에 쏠리고, 노는 아래 띠에서 젓고, 갑판은 그대로.
## 쓰는 법: open() → 뒤에서 앞으로 add(…) → flush(캔버스). 그림 칸·노 젓는 값은 AllyShowData(body_region·look)에서 읽는다.

## 그물의 가로 칸 수, 세로 줄 (배 높이 몫), 돛이 갑판에 닿는 높이.
const COLS := 10
const ROWS: Array[float] = [0.0, 0.2, 0.4, 0.56, 0.69, 0.8, 0.9, 1.0]
const SAIL_FOOT := 0.56

var a: AllyShowData
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _init(data: AllyShowData) -> void:
	a = data


func open() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 배 하나: 가운데 at, 기울기 ang, side -1 = 뱃머리가 오른쪽 / +1 = 왼쪽. seed는 배마다 다른 노·돛의 때, sway = 돛 쏠림(높이 비, Hz), row_hz = 노 빠르기.
func add(at: Vector2, ang: float, size: Vector2, side: float, t: float, seed: float, sway: Vector2, row_hz: float, alpha: float) -> void:
	var xf := Transform2D(ang, Vector2(-1.0 if side > 0.0 else 1.0, 1.0), 0.0, at)
	var band := a.look.band
	var sheet := Vector2(a.atlas.get_size())
	var row := (t * row_hz + seed * 0.37) * TAU
	var wind := (t + seed * 0.61) * TAU * sway.y
	var oar := a.look.band_shear * size.y * (band.y - band.x)
	for r in ROWS.size():
		var y := ROWS[r]
		for c in COLS + 1:
			var x := float(c) / COLS
			var dx := size.y * sway.x * maxf(1.0 - y / SAIL_FOOT, 0.0) * (sin(wind + x * 4.0) + 0.6 * sin(seed * 2.1))
			if y > band.x:
				dx += oar * (y - band.x) / (band.y - band.x) * sin(row) * (1.0 - smoothstep(0.5, 0.62, x))
			_pts.append(xf * Vector2((x - 0.5) * size.x + dx, (y - 0.5) * size.y))
			_uvs.append((a.body_region.position + Vector2(x, y) * a.body_region.size) / sheet)
			_cols.append(Color(a.body_color, a.body_color.a * alpha))
			if r > 0 and c > 0:
				var o := _pts.size() - 1
				_idx.append_array([o, o - 1, o - COLS - 1, o - 1, o - COLS - 2, o - COLS - 1])


## 모은 배를 한 번에 그린다. 그린 척 수.
func flush(ci: CanvasItem) -> int:
	if _idx.is_empty():
		return 0
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), a.atlas.get_rid())
	return _pts.size() / (ROWS.size() * (COLS + 1))
