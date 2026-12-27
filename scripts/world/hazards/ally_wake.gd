class_name AllyWake
extends RefCounted
## 배 물길 (33, 한산·명량·노량): 이어진 면이 아니라, 배가 떨구고 간 짧은 흰 거품 획들이 두 갈래로 벌어지며 저마다 끊겨 마른다. 가운데는 바닥이 비친다.
## 짙은 물은 배 바로 뒤 짧은 길이만. 쓰는 법: open(화면 폭) → track(…)·dash(…)·deep(…) → flush(캔버스). 그리기 두 번 (짙은 물, 거품).

const SEGS := 2
const LINK: Array[int] = [0, 1, 2, 1, 3, 2]
const REF := 0.38  ## 값을 정한 배 폭 (화면 몫)


## 한 그림의 띠들 (한 번에 그린다).
class Strips:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	func clear() -> void:
		pts.clear()
		uvs.clear()
		cols.clear()
		idx.clear()

	func draw(ci: CanvasItem, tex: Texture2D) -> int:
		if idx.is_empty() or tex == null:
			return 0
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
		return 1


var d: AllyWakeData
var _w := 720.0
var _drops: Dictionary = {}  # (배, 번호) → [자리, 쪽, 달리던 몫]: 떨군 자리에 그대로 남는다
var _foam := Strips.new()
var _deep := Strips.new()


func _init(data: AllyWakeData) -> void:
	d = data


## 새 장면: 떨군 거품을 잊는다.
func reset() -> void:
	_drops.clear()


func open(width: float) -> void:
	_w = width
	_foam.clear()
	_deep.clear()


## 고른 0~1 (번호·씨앗마다 늘 같은 값).
static func dice(k: float, seed: float) -> float:
	return fposmod(sin(k * 12.9898 + seed * 78.233) * 43758.5453, 1.0)


## 움직이는 배 하나: where(때) = 배 물 닿는 자리(px), from ~ to = 거품을 떨구는 때. 서 있는 동안은 작게.
func track(where: Callable, from: float, to: float, u: float, seed: float, ship: float, alpha: float) -> void:
	var first := maxi(ceili((u - d.life.y - from) / d.every), 0)
	var last := floori((minf(u, to) - from) / d.every)
	for k in range(first, last + 1):
		var b := from + k * d.every
		var key := Vector2i(roundi(seed), k)
		if not _drops.has(key):
			var p: Vector2 = where.call(b)
			var v: Vector2 = (where.call(b + 0.02) - p) / 0.02
			_drops[key] = [p, v.normalized() if v.length() > 1.0 else Vector2.UP, clampf(v.length() / (d.full_speed * _w), 0.0, 1.0)]
		var drop: Array = _drops[key]
		var at: Vector2 = drop[0]
		var way: Vector2 = drop[1]
		var size: float = lerpf(d.idle, 1.0, drop[2]) * ship
		for side: float in [-1.0, 1.0]:
			var life := lerpf(d.life.x, d.life.y, dice(k, seed + side))
			var out := d.start * ship + d.drift * ship * (1.0 - exp(-3.0 * (u - b) / life))
			dash(at + way.orthogonal() * side * out * _w, way, side, (u - b) / life, k + seed * 7.0, size, alpha)
	var now: Vector2 = where.call(u)
	var speed: Vector2 = (now - where.call(u - 0.02)) / 0.02
	var fast := clampf(speed.length() / (d.full_speed * _w), 0.0, 1.0)
	if u >= from and u <= to and fast > 0.05:
		deep(now, speed.normalized(), ship, alpha * fast)


## 거품 획 하나: at 가운데, way = 배가 간 쪽, side = 갈래, age 0 → 1 (1 = 다 마름). 마를수록 가늘고 짧고 옅다.
func dash(at: Vector2, way: Vector2, side: float, age: float, seed: float, size: float, alpha: float) -> void:
	if age <= 0.0 or age >= 1.0 or alpha <= 0.0:
		return
	var dry := 1.0 - age
	var r := dice(seed, 3.0)
	var ln := d.dash.x * _w * size * lerpf(0.6, 1.25, r) * lerpf(0.45, 1.0, dry)
	var th := d.dash.y * _w * size * lerpf(0.7, 1.4, dice(seed, 5.0)) * sqrt(dry)
	var x := way.rotated(side * d.splay * lerpf(0.5, 1.1, dice(seed, 9.0)))  # 앞은 배 쪽, 뒤는 밖으로
	var n := x.orthogonal() * side
	var bend := (dice(seed, 13.0) - 0.5) * th * 1.4
	var col := Color(d.foam_color, d.foam_color.a * alpha * minf(age / 0.08, 1.0) * minf(dry * 1.8, 1.0))
	var cut := (1.0 - d.piece) * 0.6 * dice(seed, 17.0)
	_strip(_foam, at + x * ln * 0.5, -x * ln, n * th, bend * n, Vector2(cut, cut + d.piece), Vector2(0.0, 1.0), col, Color(col, col.a * 0.25))


## 배 바로 뒤 짙은 물: 짧게, 뒤로 갈수록 사라진다.
func deep(at: Vector2, way: Vector2, ship: float, alpha: float) -> void:
	if d.deep_tex == null or alpha <= 0.0:
		return
	var col := Color(d.deep_color, d.deep_color.a * alpha)
	_strip(_deep, at, -way * d.deep.x * ship * _w, way.orthogonal() * d.deep.y * ship * _w, Vector2.ZERO,
		Vector2(d.deep_part, 0.0), Vector2(0.0, 1.0), col, Color(col, 0.0))


## 띠 하나: from에서 along만큼, 가운데가 bow만큼 휜다. ends = UV x (처음, 끝), rows = UV y (n 쪽, 반대쪽).
func _strip(m: Strips, from: Vector2, along: Vector2, n: Vector2, bow: Vector2, ends: Vector2, rows: Vector2, c0: Color, c1: Color) -> void:
	var o := m.pts.size()
	var half := n * 0.5
	for k in SEGS + 1:
		var q := float(k) / SEGS
		var c := from + along * q + bow * sin(q * PI)
		var x := lerpf(ends.x, ends.y, q)
		var col := c0.lerp(c1, q)
		m.pts.append(c + half)
		m.pts.append(c - half)
		m.uvs.append(Vector2(x, rows.x))
		m.uvs.append(Vector2(x, rows.y))
		m.cols.append(col)
		m.cols.append(col)
	_link(m.idx, o)


## 띠 하나의 잇는 차례.
func _link(idx: PackedInt32Array, o: int) -> void:
	for k in SEGS:
		var i := o + k * 2
		for step: int in LINK:
			idx.append(i + step)


## 그린 횟수.
func flush(ci: CanvasItem) -> int:
	return _deep.draw(ci, d.deep_tex) + _foam.draw(ci, d.foam_tex)


## 지금 모은 거품 획 수 (시험).
func dashes() -> int:
	return _foam.pts.size() / ((SEGS + 1) * 2)
