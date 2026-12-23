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


## count개 같은 색. (네 점은 바로 넣고, 여럿은 채운 배열 하나를 붙인다 — 하나씩 적던 것 12-23)
func _colors(color: Color, count: int) -> void:
	if count == 4:
		colors.append(color)
		colors.append(color)
		colors.append(color)
		colors.append(color)
		return
	var fill := PackedColorArray()
	fill.resize(count)
	fill.fill(color)
	colors.append_array(fill)


## 첫 점 번호 → 그 네모·부채꼴의 세모 차례 (늘 같은 값이라 한 번만 만든다, 12-23: 맞은 자리마다 붓 그림 수십 장이라
## 여섯 칸을 하나씩 적는 것이 기술 틀에서 맞음 효과의 3할이었다).
static var _quad_cache: Dictionary = {}
static var _fan_cache: Dictionary = {}


## 네 점(i..i+3) 사각형: 0-1-2, 0-2-3.
func _quad_indices(i: int) -> void:
	var got: Variant = _quad_cache.get(i)
	if got == null:
		got = PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3])
		if _quad_cache.size() < _CACHE_MAX:
			_quad_cache[i] = got
	indices.append_array(got)


## 네모 n개가 차례로 놓인 세모 차례 (0..4n-1): 네모만 모은 그리기가 틀마다 다시 적지 않게.
static var _run := PackedInt32Array()


static func quad_run(n: int) -> PackedInt32Array:
	while _run.size() < n * 6:
		var i := _run.size() / 6 * 4
		_run.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))
	return _run.slice(0, n * 6)


## 마디마다 두 점(a, b)인 띠에서 첫 점 i인 한 칸: a0-b0-b1, a0-b1-a1 (네모 조각 하나와 같은 두 세모).
static var _ribbon_cache: Dictionary = {}


static func ribbon_idx(i: int) -> PackedInt32Array:
	var got: Variant = _ribbon_cache.get(i)
	if got == null:
		got = PackedInt32Array([i, i + 1, i + 3, i, i + 3, i + 2])
		if _ribbon_cache.size() < _CACHE_MAX:
			_ribbon_cache[i] = got
	return got


## 같은 띠를 세로 칸으로: a0-a1-b1, a0-b1-b0 (먹 털기 획 조각과 같은 두 세모).
static var _ladder_cache: Dictionary = {}


static func ladder_idx(i: int) -> PackedInt32Array:
	var got: Variant = _ladder_cache.get(i)
	if got == null:
		got = PackedInt32Array([i, i + 2, i + 3, i, i + 3, i + 1])
		if _ladder_cache.size() < _CACHE_MAX:
			_ladder_cache[i] = got
	return got


## 가운데 c와 둘레 n점의 부채꼴 삼각형.
func _fan_indices(c: int, n: int) -> void:
	var key := c * 1024 + n
	var got: Variant = _fan_cache.get(key)
	if got == null:
		var fan := PackedInt32Array()
		for i in n:
			fan.append(c)
			fan.append(c + 1 + i)
			fan.append(c + 1 + (i + 1) % n)
		got = fan
		if _fan_cache.size() < _CACHE_MAX:
			_fan_cache[key] = fan
	indices.append_array(got)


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


## stamp의 그림 좌표 넷: 그대로 · 좌우 뒤집음 · 위아래 뒤집음 · 둘 다.
static var _corner_uv: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]),
	PackedVector2Array([Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]),
	PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]),
	PackedVector2Array([Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)])]


## 그림 한 장을 xf 자리의 rect에 (draw_set_transform + draw_texture_rect와 같다: 음수 크기는 엔진처럼 자리는 두고 그림만 뒤집음).
func stamp(xf: Transform2D, rect: Rect2, color: Color) -> void:
	var s := rect.size.abs()
	var a := xf * rect.position
	var x := xf.x * s.x
	var y := xf.y * s.y
	var i := points.size()
	points.append(a)
	points.append(a + x)
	points.append(a + x + y)
	points.append(a + y)
	uvs.append_array(_corner_uv[(1 if rect.size.x < 0.0 else 0) + (2 if rect.size.y < 0.0 else 0)])
	colors.append(color)
	colors.append(color)
	colors.append(color)
	colors.append(color)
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
