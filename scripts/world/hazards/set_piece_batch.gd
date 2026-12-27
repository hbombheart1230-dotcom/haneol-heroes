class_name SetPieceBatch
extends RefCounted
## 같은 그림 여러 조각을 그리기 한 번으로 (33 기병·보병 장면의 먼지·깃발·창): 돌려 놓은 네모 조각(quad)과 이어진 띠(strip)를 모아 flush에서 한 번에 그린다.

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func open() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 중심 c에 크기 size, 각 ang(라디안), 그림 전체를 한 조각으로. flip_x면 좌우 뒤집어.
func quad(c: Vector2, size: Vector2, ang: float, col: Color, flip_x: bool = false) -> void:
	var xf := Transform2D(ang, c)
	var h := size * 0.5
	var u0 := 1.0 if flip_x else 0.0
	var o := _pts.size()
	_pts.append_array([xf * Vector2(-h.x, -h.y), xf * Vector2(h.x, -h.y), xf * Vector2(h.x, h.y), xf * Vector2(-h.x, h.y)])
	_uvs.append_array([Vector2(u0, 0), Vector2(1.0 - u0, 0), Vector2(1.0 - u0, 1), Vector2(u0, 1)])
	_cols.append_array([col, col, col, col])
	_idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


## 점 줄을 따라 이어진 띠: 점마다 반폭 half[i]와 색 cols[i], 그림 가로가 처음 → 끝으로.
func strip(points: PackedVector2Array, half: PackedFloat32Array, cols: PackedColorArray) -> void:
	var n := points.size()
	if n < 2:
		return
	var o := _pts.size()
	for k in n:
		var a := points[maxi(k - 1, 0)]
		var b := points[mini(k + 1, n - 1)]
		var nrm := (b - a).orthogonal().normalized() * half[k]
		var ux := float(k) / float(n - 1)
		_pts.append_array([points[k] - nrm, points[k] + nrm])
		_uvs.append_array([Vector2(ux, 0), Vector2(ux, 1)])
		_cols.append_array([cols[k], cols[k]])
		if k > 0:
			var i := o + k * 2
			_idx.append_array([i - 2, i - 1, i + 1, i - 2, i + 1, i])


func flush(ci: CanvasItem, tex: Texture2D) -> int:
	if _idx.is_empty() or tex == null:
		return 0
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	return 1
