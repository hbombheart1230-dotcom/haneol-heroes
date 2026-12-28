class_name InkStrips
extends RefCounted
## 휜 띠와 네모 조각을 모아 그리기 한 번으로 (33 아군 장면: 용의 몸·갈기, 넝쿨 줄기·잎). open() → edge()·box() → flush().

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func open() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 띠의 가로 한 줄 (p, q). joined면 앞 줄과 잇는다. at = 그림의 가로 몫 (upright면 세로 몫).
func edge(p: Vector2, q: Vector2, at: float, col: Color, joined: bool, upright: bool = false) -> void:
	var o := _pts.size()
	_pts.push_back(p)  # 넷씩 배열을 만들어 붙이면 한 틀에 천 번 넘는 줄에서 느리다
	_pts.push_back(q)
	_uvs.push_back(Vector2(0, at) if upright else Vector2(at, 0))
	_uvs.push_back(Vector2(1, at) if upright else Vector2(at, 1))
	_cols.push_back(col)
	_cols.push_back(col)
	if joined:
		_idx.push_back(o - 2)
		_idx.push_back(o - 1)
		_idx.push_back(o + 1)
		_idx.push_back(o - 2)
		_idx.push_back(o + 1)
		_idx.push_back(o)


## 변환한 네모 조각 (part = 그림에서 쓸 자리, 0~1).
func box(xf: Transform2D, r: Rect2, part: Rect2, col: Color) -> void:
	var o := _pts.size()
	_pts.append_array([xf * r.position, xf * Vector2(r.end.x, r.position.y), xf * r.end, xf * Vector2(r.position.x, r.end.y)])
	_uvs.append_array([part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)])
	_cols.append_array([col, col, col, col])
	_idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


## 그린 수 (0 또는 1).
func flush(ci: CanvasItem, tex: Texture2D) -> int:
	if _idx.is_empty() or tex == null:
		return 0
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	return 1
