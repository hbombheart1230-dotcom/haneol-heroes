class_name QuadBatch
extends RefCounted
## 네모 조각 묶음: 같은 그림의 조각들을 모아 그리기 한 번으로 낸다.

const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const TURN: Array[int] = [0, 1, 2, 0, 2, 3]

var pts := PackedVector2Array()
var uvs := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()


func open() -> void:
	pts.clear()
	uvs.clear()
	cols.clear()
	idx.clear()


## box = xf 안의 네모(px), uv = 그림 몫 (0~1, 폭이 음수면 거울).
func add(xf: Transform2D, box: Rect2, uv: Rect2, c: Color) -> void:
	var o := pts.size()
	for q in CORNERS:
		pts.append(xf * (box.position + q * box.size))
		uvs.append(uv.position + q * uv.size)
		cols.append(c)
	for k in TURN:
		idx.append(o + k)


## 그린 횟수 (0 또는 1).
func flush(cv: CanvasItem, tex: Texture2D) -> int:
	if idx.is_empty():
		return 0
	RenderingServer.canvas_item_add_triangle_array(cv.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	return 1
