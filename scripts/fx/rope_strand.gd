class_name RopeStrand
extends RefCounted
## 밧줄 띠 그물 모으기 (12-23): 점 줄 여럿 + 흙먼지를 그리기 한 번으로 (rope_strand 셰이더, 그림 없음). clear() → line()·puff() → flush(캔버스).

const SHADER := preload("res://shaders/rope_strand.gdshader")

static var _mat: ShaderMaterial

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	return _mat


func clear() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 줄 하나: 굵기 고르게. walked = 앞 도막까지의 길이 (꼬임이 이어지게). 반환 = 끝까지의 길이.
func line(at: PackedVector2Array, wide: float, col: Color, walked: float = 0.0, shift: Vector2 = Vector2.ZERO) -> float:
	var n := at.size()
	if n < 2:
		return walked
	for i in n:
		var side := (at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).orthogonal().normalized() * wide * 0.5
		if i > 0:
			walked += at[i].distance_to(at[i - 1])
		var k := _pts.size()
		_pts.append(at[i] + side + shift)
		_pts.append(at[i] - side + shift)
		_uvs.append(Vector2(walked, 0.0))
		_uvs.append(Vector2(walked, 1.0))
		_cols.append(col)
		_cols.append(col)
		if i > 0:
			_idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	return walked


## 흙먼지 한 덩이.
func puff(at: Vector2, px: float, col: Color) -> void:
	var k := _pts.size()
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		_pts.append(at + (c - Vector2(0.5, 0.5)) * Vector2(px, px * 0.7))
		_uvs.append(Vector2(-2.0 - c.x, c.y))
		_cols.append(col)
	_idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs)
