class_name StarTail
extends RefCounted
## 별 뒤에 끌리는 붓 꼬리들 (32): 떠도는 별(OrbitStars)의 꼬리와 같은 붓 획·같은 금빛. 꼬리가 몇이든 그리기 한 번.

const ART := preload("res://assets/vfx/brush_line.png")  # 머리가 굵고 끝이 가늘게 빠지는 한 획
const HOT := Color(1.0, 0.98, 0.9, 1.0)  # 별 가까이는 흰빛, 뒤로 갈수록 주황 금빛
const EMBER := Color(1.0, 0.55, 0.12, 1.0)
const INK := Color(0.16, 0.07, 0.02, 0.75)

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


## 길 하나 (머리 → 끝). 밑 먹 그림자와 빛 두 겹.
func add(way: PackedVector2Array, px: float, fade: float) -> void:
	if way.size() < 2 or fade <= 0.0:
		return
	for ink: bool in [true, false]:
		var w := px * 0.5 * (1.4 if ink else 1.0)
		for k in way.size():
			var f := float(k) / (way.size() - 1)
			var side := (way[mini(k + 1, way.size() - 1)] - way[maxi(k - 1, 0)]).orthogonal().normalized() * w * lerpf(1.0, 0.12, f)  # 끝은 가늘게
			var base := INK if ink else HOT.lerp(EMBER, minf(f * 1.8, 1.0))
			var c := Color(base, base.a * fade * (1.0 - f * f))
			var at := _pts.size()
			_pts.append_array([way[k] - side, way[k] + side])
			_cols.append_array([c, c])
			_uvs.append_array([Vector2(f, 0), Vector2(f, 1)])
			if k < way.size() - 1:
				_idx.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())


static func star(c: CanvasItem, art: Texture2D, at: Vector2, size: Vector2, color: Color) -> void:
	if art and color.a > 0.0:
		var rim := size * 1.16  # 얇은 먹 테: 금빛 바닥에서도 별 모양이 보이게
		c.draw_texture_rect(art, Rect2(at - rim * 0.5, rim), false, Color(INK, INK.a * color.a))
		c.draw_texture_rect(art, Rect2(at - size * 0.5, size), false, color)
