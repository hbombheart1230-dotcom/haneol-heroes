class_name BrushRibbons
extends RefCounted
## 붓 획을 삼각형 한 묶음으로 모아 그리기 호출 하나로 (덩굴 줄기·잎·덩굴손 수십 획). 그림은 붓 획 한 장(InkPaint.STROKE)의 털 결만 쓴다.
## clear() → ribbon()·leaf() 여러 번 → flush(캔버스).

const TEX := InkPaint.STROKE
const GRAIN := Vector2(0.14, 0.62)  ## 그림에서 고른 털 결 구간 (양 끝의 갈라진 털·붓끝 빼고), 길이 따라 되짚어 왕복
const GRAIN_PX := 300.0

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func clear() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 획 하나: 자리마다 굵기·색. from = 획 시작까지의 길이(px, 털 결이 이어지게).
func ribbon(at: PackedVector2Array, wide: PackedFloat32Array, col: PackedColorArray, from: float = 0.0) -> void:
	var n := at.size()
	if n < 2:
		return
	var gone := from
	for i in n:
		var a := at[maxi(i - 1, 0)]
		var b := at[mini(i + 1, n - 1)]
		var side := (b - a).orthogonal().normalized() * wide[i] * 0.5
		if i > 0:
			gone += at[i].distance_to(at[i - 1])
		var u := lerpf(GRAIN.x, GRAIN.y, pingpong(gone / GRAIN_PX, 1.0))
		var k := _pts.size()
		_pts.append(at[i] - side)
		_pts.append(at[i] + side)
		_uvs.append(Vector2(u, 0.06))
		_uvs.append(Vector2(u, 0.94))
		_cols.append(col[i])
		_cols.append(col[i])
		if i > 0 and (wide[i] > 0.1 or wide[i - 1] > 0.1):
			_idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])


## 부채꼴로 채운 조각 (잎 반쪽): 첫 점이 부채 축.
func fan(at: PackedVector2Array, col: Color) -> void:
	var k := _pts.size()
	for i in at.size():
		_pts.append(at[i])
		_uvs.append(Vector2(lerpf(0.3, 0.55, float(i) / at.size()), 0.5 if i == 0 else 0.3))
		_cols.append(col)
		if i > 1:
			_idx.append_array([k, k + i - 1, k + i])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), TEX.get_rid())
