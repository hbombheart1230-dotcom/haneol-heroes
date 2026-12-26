class_name SundialNeedle
extends RefCounted
## 해시계 바늘 한 자루 (32, 메인 12-26): 완성에서 도는 그 바늘 그림(SkillVfxData.hand_art) 그대로를 변형이 함께 쓴다. 새 그림·새 색 없음.
## 도는 그늘은 이 바늘이 한 바퀴 쓸고, 멎은 바늘은 이 바늘이 멎었다가 꽂힌다. 여러 자루(잔상)도 그리기 한 번.

const ART := preload("res://assets/vfx/sundial_hand.png")
const ROOT := 0.01   ## 그림에서 바늘의 뿌리와 끝이 놓인 자리 (폭의 몫), 곧은 날은 높이의 가운데
const TIP := 0.8
const EDGE := 0.505
const THICK := 160.0  ## 그림 높이 (px): 완성의 바늘과 같은 굵기
const SHADOW := Color(0.08, 0.05, 0.03, 0.45)

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


## 뿌리 root에서 끝 tip까지 한 자루.
func add(root: Vector2, tip: Vector2, c: Color, thick: float = THICK) -> void:
	if c.a <= 0.0 or root.distance_squared_to(tip) < 1.0:
		return
	var step := (tip - root) / (TIP - ROOT)
	var side := step.orthogonal().normalized() * -thick  # 화면에서 시계 방향 쪽이 바늘의 배 (완성과 같다)
	var from := root - step * ROOT
	var n := _pts.size()
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		_pts.append(from + step * q.x + side * (q.y - EDGE))
		_cols.append(c)
		_uvs.append(q)
	_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())
