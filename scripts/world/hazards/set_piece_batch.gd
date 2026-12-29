class_name SetPieceBatch
extends RefCounted
## 같은 그림 여러 조각을 그리기 한 번으로 (33 기병·보병 장면의 먼지·깃발·창): 돌려 놓은 네모 조각(quad)과 이어진 띠(strip)를 모아 flush에서 한 번에 그린다.

static var _quads := PackedInt32Array()  ## 네모 조각의 점 번호를 차례로 늘어놓은 것 (한 번 지어 잘라 쓴다)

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
	var cs := cos(ang)
	var sn := sin(ang)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var u0 := 1.0 if flip_x else 0.0
	var o := _pts.size()
	# 임시 배열 없이 바로 채움 (프레임마다 수백 번 불려서 GC가 안 생기게)
	_pts.resize(o + 4)
	_uvs.resize(o + 4)
	_cols.resize(o + 4)
	_pts[o] = Vector2(c.x + cs * -hx - sn * -hy, c.y + sn * -hx + cs * -hy)
	_pts[o + 1] = Vector2(c.x + cs * hx - sn * -hy, c.y + sn * hx + cs * -hy)
	_pts[o + 2] = Vector2(c.x + cs * hx - sn * hy, c.y + sn * hx + cs * hy)
	_pts[o + 3] = Vector2(c.x + cs * -hx - sn * hy, c.y + sn * -hx + cs * hy)
	_uvs[o] = Vector2(u0, 0.0)
	_uvs[o + 1] = Vector2(1.0 - u0, 0.0)
	_uvs[o + 2] = Vector2(1.0 - u0, 1.0)
	_uvs[o + 3] = Vector2(u0, 1.0)
	_cols[o] = col
	_cols[o + 1] = col
	_cols[o + 2] = col
	_cols[o + 3] = col
	var k := _idx.size()
	_idx.resize(k + 6)
	_idx[k] = o
	_idx[k + 1] = o + 1
	_idx[k + 2] = o + 2
	_idx[k + 3] = o
	_idx[k + 4] = o + 2
	_idx[k + 5] = o + 3


## 네모 조각 from번째부터 to번째 앞까지의 점 번호: 조각마다 점 넷.
static func quad_idx(from: int, to: int) -> PackedInt32Array:
	for q in range(_quads.size() / 6, to):
		_quads.append_array([q * 4, q * 4 + 1, q * 4 + 2, q * 4, q * 4 + 2, q * 4 + 3])
	return _quads.slice(from * 6, to * 6)


func size() -> int:
	return _pts.size()


## from번째 점부터 모은 네모 조각들을 떠 둔다. again이 그대로 다시 잇는다 (네모 조각만 모은 묶음에서).
func taken(from: int) -> Array:
	return [_pts.slice(from), _uvs.slice(from), _cols.slice(from)]


func again(kept: Array) -> void:
	var o := _pts.size()
	_pts.append_array(kept[0])
	_uvs.append_array(kept[1])
	_cols.append_array(kept[2])
	_idx.append_array(quad_idx(o / 4, _pts.size() / 4))


## 점 줄을 따라 이어진 띠: 점마다 반폭 half[i]와 색 cols[i], 그림 가로가 처음 → 끝으로. v0~v1 = 그림에서 쓰는 줄 (뒤집으면 위아래 뒤집힘).
func strip(points: PackedVector2Array, half: PackedFloat32Array, cols: PackedColorArray, v0: float = 0.0, v1: float = 1.0) -> void:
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
		_uvs.append_array([Vector2(ux, v0), Vector2(ux, v1)])
		_cols.append_array([cols[k], cols[k]])
		if k > 0:
			var i := o + k * 2
			_idx.append_array([i - 2, i - 1, i + 1, i - 2, i + 1, i])


## 가장자리가 부드럽게 옅어지는 띠 (붓 그림 가로·세로 끝이 네모로 끊겨 보이지 않게): 단면마다 점 넷 (바깥 둘은 투명, 안쪽 둘이 제 색),
## 처음·끝 단면도 투명으로 시작해 fade 몫 안에 제 색이 된다. edge = 폭의 바깥 몫 (0~0.5), fade = 처음·끝 단면 수.
func strip_soft(points: PackedVector2Array, half: PackedFloat32Array, cols: PackedColorArray, edge: float, fade: int = 1) -> void:
	var n := points.size()
	if n < 2:
		return
	var o := _pts.size()
	var e := clampf(edge, 0.0, 0.5)
	for k in n:
		var a := points[maxi(k - 1, 0)]
		var b := points[mini(k + 1, n - 1)]
		var nrm := (b - a).orthogonal().normalized() * half[k]
		var ux := float(k) / float(n - 1)
		var c := cols[k]
		var ends := clampf(float(mini(k, n - 1 - k)) / float(maxi(fade, 1)), 0.0, 1.0)
		c.a *= ends
		var clear := Color(c, 0.0)
		_pts.append_array([points[k] - nrm, points[k] - nrm * (1.0 - 2.0 * e), points[k] + nrm * (1.0 - 2.0 * e), points[k] + nrm])
		_uvs.append_array([Vector2(ux, 0.0), Vector2(ux, e), Vector2(ux, 1.0 - e), Vector2(ux, 1.0)])
		_cols.append_array([clear, c, c, clear])
		if k > 0:
			var i := o + k * 4
			for j in 3:
				_idx.append_array([i - 4 + j, i - 3 + j, i + 1 + j, i - 4 + j, i + 1 + j, i + j])


## 붓 획 한 줄: points의 peak 몫에서 가장 굵고(wide px) 진하며, 양끝은 가늘고 옅게 마른다.
func brush(points: PackedVector2Array, wide: float, a: float, peak: float, tint: Color) -> void:
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in points.size():
		var f := k / float(points.size() - 1)
		var body := smoothstep(0.0, peak, f) if f < peak else pow(1.0 - (f - peak) / (1.0 - peak), 0.8)
		half.append(wide * (0.12 + 0.88 * body) * 0.5)
		cols.append(Color(tint, tint.a * a * body))
	strip(points, half, cols)


func flush(ci: CanvasItem, tex: Texture2D) -> int:
	if _idx.is_empty() or tex == null:
		return 0
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	return 1
