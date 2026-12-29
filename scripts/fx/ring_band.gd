class_name RingBand
extends RefCounted
## 붓 고리 그림을 획만 가늘게 (FxLayer.add_ring band): 바깥 끝은 그대로, 안쪽 끝이 다가온다. 먹 외곽선까지 그리기 한 번.

const INNER := 0.72  ## 고리 그림에서 획의 안쪽 끝 (반 폭의 몫, ink_ring.png)
const STEPS := 48


## size: 그림의 지름 px, band: 획 굵기 (1 = 그림 그대로).
static func draw(on: CanvasItem, tex: Texture2D, pos: Vector2, size: float, rot: float, col: Color, band: float, feel: CombatFeelData) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var tris := PackedInt32Array()
	var layers: Array = [[size, col]]
	if feel.fx_ink_outline > 0.0:  # 먹 외곽선 먼저 (FxLayer._tex_draw와 같게)
		layers.push_front([size * feel.fx_ring_outline_scale, Color(Ink.INK, col.a * feel.fx_ink_outline)])
	for l: Array in layers:
		var half := float(l[0]) * 0.5
		var near := half - (1.0 - INNER) * band * size * 0.5 * (float(l[0]) / size)
		var at := pts.size()
		for i in STEPS + 1:
			var way := Vector2.from_angle(TAU * i / STEPS)
			var turned := way.rotated(rot)
			pts.append(pos + turned * half)
			uvs.append(Vector2(0.5, 0.5) + way * 0.5)
			pts.append(pos + turned * near)
			uvs.append(Vector2(0.5, 0.5) + way * 0.5 * INNER)
			cols.append(l[1])
			cols.append(l[1])
			if i > 0:
				var n := at + i * 2
				tris.append_array([n - 2, n, n + 1, n - 2, n + 1, n - 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
