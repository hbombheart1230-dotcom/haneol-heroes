class_name InkBatch
extends RefCounted
## 먹 획·덩어리를 모아 한 번에 그리기 (Ink.stroke·Ink.blob와 같은 모양·같은 색): draw_colored_polygon은 그릴 때마다
## 그리기 호출이 하나씩 들어 (GL 호환 렌더러는 다각형을 묶지 않는다) 풀숲처럼 획이 수백 개면 폰에서 무겁다.
## 여기 모은 삼각형을 canvas_item_add_triangle_array 한 번으로 낸다 (넣은 차례 = 그리는 차례, 겹침 그대로).
## 2026-11-26 초충도 끊김: 풀숲 장치가 한 프레임 약 480 그리기 호출 (tools/perf/mid_boss_perf.gd --offclass=GrassHide,GrassFire).
## 같은 날 광개토 1번 벼락: 맞은 자리 효과(HitImpactLayer)의 번개 줄기·방울·심이 하나씩 그리기 호출.

var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
## 그림을 입힐 때만 (tex_quad): 꼭짓점마다 그림 좌표. 한 묶음은 그림 한 장 (flush의 tex).
var uvs := PackedVector2Array()


func clear() -> void:
	points.clear()
	colors.clear()
	indices.clear()
	uvs.clear()


## Ink.stroke와 같은 네 점 (a, 35% 지점 ± 굵기) 붓 획.
## (2026-12-03 한가한 틀 측정: 획마다 임시 Packed 배열 둘을 만들던 것 → 바로 넣기. 점·차례 그대로)
func stroke(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var d := b - a
	if d.length_squared() < 0.01:
		return
	var n := d.orthogonal().normalized() * width * 0.5
	var mid := a + d * 0.35
	var i := points.size()
	points.append(a)
	points.append(mid + n)
	points.append(b)
	points.append(mid - n * 0.7)
	_colors(color, 4)
	_quad_indices(i)


## Ink.blob와 같은 18점 덩어리 (가운데에서 부채꼴로).
## 단위 모양(흔들림 포함)은 (seed, rough, squash)마다 한 번만 계산해 둔다 — 들불·풀숲은 seed가 칸 번호라 늘 같다.
func blob(center: Vector2, radius: float, color: Color, seed: float = 0.0, rough: float = 0.12, squash: float = 1.0) -> void:
	var c := points.size()
	points.append(center)
	points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), center) * _blob_unit(seed, rough, squash))
	_colors(color, BLOB_N + 1)
	_fan_indices(c, BLOB_N)


const BLOB_N := 18
const _CACHE_MAX := 4096
static var _blob_cache: Dictionary = {}


## 반지름 1, 가운데 0인 덩어리 둘레 18점 (Ink.blob와 같은 식).
static func _blob_unit(seed: float, rough: float, squash: float) -> PackedVector2Array:
	var key := Vector3(seed, rough, squash)
	var got: Variant = _blob_cache.get(key)
	if got != null:
		return got
	var out := PackedVector2Array()
	out.resize(BLOB_N)
	for i in BLOB_N:
		var a := TAU * i / BLOB_N
		var wobble := 1.0 + rough * (sin(a * 3.0 + seed) * 0.6 + sin(a * 7.0 + seed * 2.3) * 0.4)
		out[i] = Vector2(cos(a), sin(a) * squash) * wobble
	if _blob_cache.size() >= _CACHE_MAX:  # 처치 자국처럼 seed가 제멋대로인 것이 쌓이지 않게
		_blob_cache.clear()
	_blob_cache[key] = out
	return out


## count개 같은 색.
func _colors(color: Color, count: int) -> void:
	var k := colors.size()
	colors.resize(k + count)
	for j in count:
		colors[k + j] = color


## 네 점(i..i+3) 사각형: 0-1-2, 0-2-3.
func _quad_indices(i: int) -> void:
	var k := indices.size()
	indices.resize(k + 6)
	indices[k] = i
	indices[k + 1] = i + 1
	indices[k + 2] = i + 2
	indices[k + 3] = i
	indices[k + 4] = i + 2
	indices[k + 5] = i + 3


## 가운데 c와 둘레 n점의 부채꼴 삼각형.
func _fan_indices(c: int, n: int) -> void:
	var k := indices.size()
	indices.resize(k + n * 3)
	for i in n:
		indices[k] = c
		indices[k + 1] = c + 1 + i
		indices[k + 2] = c + 1 + (i + 1) % n
		k += 3


## 네 점 사각형 (draw_colored_polygon(네 점)과 같다: 0-1-2, 0-2-3).
func quad(pts: PackedVector2Array, color: Color) -> void:
	var i := points.size()
	points.append_array(pts)
	_colors(color, 4)
	_quad_indices(i)


## 채운 원 (draw_circle과 같은 모양: 작은 원은 SEGMENTS각형이면 눈으로 같다). 단위 원은 각 수마다 한 번만.
const SEGMENTS := 24
static var _circle_cache: Dictionary = {}


func circle(center: Vector2, radius: float, color: Color, segments: int = SEGMENTS) -> void:
	if radius <= 0.0:
		return
	var c := points.size()
	points.append(center)
	points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), center) * _circle_unit(segments))
	_colors(color, segments + 1)
	_fan_indices(c, segments)


static func _circle_unit(segments: int) -> PackedVector2Array:
	var got: Variant = _circle_cache.get(segments)
	if got != null:
		return got
	var out := PackedVector2Array()
	out.resize(segments)
	for k in segments:
		out[k] = Vector2.from_angle(TAU * k / segments)
	_circle_cache[segments] = out
	return out


## 굵기 width 곧은 선 (draw_line과 같다: 양끝 그대로의 사각형).
func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var d := b - a
	if d.length_squared() < 0.0001:
		return
	var n := d.orthogonal().normalized() * width * 0.5
	quad(PackedVector2Array([a + n, b + n, b - n, a - n]), color)


## Ink.splash와 같은 먹물 튀김: 가운데 덩어리 + 둘레 방울 여섯.
func splash(center: Vector2, radius: float, color: Color, seed: float = 0.0) -> void:
	blob(center, radius * 0.55, color, seed, 0.3)
	for i in 6:
		var a := seed * 1.7 + TAU * i / 6.0
		var d := radius * (0.8 + 0.3 * sin(seed + i))
		circle(center + Vector2.from_angle(a) * d, radius * (0.12 + 0.06 * cos(i + seed)), color)


## 그림 입힌 네 점 조각 (draw_polygon(네 점, 색, uv, 그림)과 같다). 그림은 flush(canvas, tex)에서 한 장.
func tex_quad(pts: PackedVector2Array, cols: PackedColorArray, quad_uvs: PackedVector2Array) -> void:
	var i := points.size()
	points.append_array(pts)
	colors.append_array(cols)
	uvs.append_array(quad_uvs)
	_quad_indices(i)


## 그림 한 장을 xf 자리의 rect에 (draw_set_transform + draw_texture_rect와 같다: 음수 크기는 엔진처럼 자리는 두고 그림만 뒤집음).
func stamp(xf: Transform2D, rect: Rect2, color: Color) -> void:
	var p := rect.position
	var s := rect.size.abs()
	var u0 := 1.0 if rect.size.x < 0.0 else 0.0
	var v0 := 1.0 if rect.size.y < 0.0 else 0.0
	var i := points.size()
	points.append(xf * p)
	points.append(xf * Vector2(p.x + s.x, p.y))
	points.append(xf * (p + s))
	points.append(xf * Vector2(p.x, p.y + s.y))
	uvs.append(Vector2(u0, v0))
	uvs.append(Vector2(1.0 - u0, v0))
	uvs.append(Vector2(1.0 - u0, 1.0 - v0))
	uvs.append(Vector2(u0, 1.0 - v0))
	_colors(color, 4)
	_quad_indices(i)


## 모은 것을 canvas에 한 번에 그리고 비운다 (_draw 안에서 부른다).
## tex가 있으면 tex_quad로 모은 것을 그 그림으로.
func flush(canvas: CanvasItem, tex: Texture2D = null) -> void:
	if not indices.is_empty():
		if tex:
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors, uvs,
				PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
		else:
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	clear()
