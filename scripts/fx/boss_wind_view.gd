class_name BossWindView
extends Node2D
## 휘어 흐르는 바람·물살 (BossWindLookData): 붓 획(BrushRibbons, 획 전부 그리기 한 번)이 구불구불 흘러 끝(대장)으로 좁아지고, 모래·물보라·나뭇조각이 함께 끌려간다.
## feed를 매 틱 받는 동안만 있고, 끊기면(부른 쪽이 멈춤·쓰러짐) 저절로 걷힌다. 자리는 획 번호로 정해져 난수를 안 쓴다.

const PHI := 0.618034
const FADE_IN := 0.22
const FADE_OUT := 0.16
const POINTS := 11

var look: BossWindLookData
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _strong := false
var _age := 0.0
var _flow := 0.0  # 흐른 길 (빨라져도 자리가 튀지 않게 쌓는다)
var _a := 0.0
var _since := 0.0
var _released := false
var _ink := BrushRibbons.new()


static func make(e: Enemy, d: BossWindLookData) -> BossWindView:
	if d == null or e == null or e.get_parent() == null:
		return null
	var v := BossWindView.new()
	v.look = d
	v.z_index = 1
	v.top_level = true
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)
	return v


## from에서 to로 흐른다. strong = 부는 중 (아니면 예고).
func feed(from: Vector2, to: Vector2, strong: bool) -> void:
	_from = from
	_to = to
	_strong = strong
	_since = 0.0


func release() -> void:
	_released = true


## 순수: 길의 u (0 시작 ~ 1 끝), 옆 자리 lane (-1~1), 획마다 다른 휨 ph.
static func at(d: BossWindLookData, from: Vector2, to: Vector2, u: float, lane: float, ph: float) -> Vector2:
	var side := (to - from).orthogonal().normalized()
	var close := lerpf(1.0, d.narrow, smoothstep(0.0, 1.0, u))  # 갈수록 모인다
	return from.lerp(to, u) + side * (lane * d.spread + sin(u * TAU * 1.1 + ph) * d.bend) * close


func _process(delta: float) -> void:
	_age += delta
	_since += delta
	var off := _released or _since > 0.2
	var want := 0.0 if off else (1.0 if _strong else look.tell_alpha)
	_a = move_toward(_a, want, delta / (FADE_IN if want > _a else FADE_OUT))
	_flow += delta * look.speed * (1.0 if _strong else look.tell_speed)
	if off and _a <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _a <= 0.0 or _from.distance_squared_to(_to) < 1.0:
		return
	_debris(look.dust, look.dusts, look.dust_size, 0.13, PI, 0.42)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)  # 획은 앞 조각의 자리·돌림을 물려받지 않게
	_ink.clear()
	for i in look.streams:
		_stream(i)
	_ink.flush(self)
	_debris(look.spray, look.sprays, look.spray_size, 0.57, PI, 0.5)
	_chips()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _lane(i: int, ofs: float) -> float:
	return fposmod(float(i) * PHI + ofs, 1.0) * 2.0 - 1.0


## 다발 하나: 가는 붓털 몇 가닥이 나란히 휘어 흐른다. 털마다 길이·굵기가 다르고, 꼬리에서 벌어졌다 머리에서 모인다.
func _stream(i: int) -> void:
	var span := 1.0 + look.length
	var head := fposmod(_flow * (0.85 + 0.3 * fposmod(float(i) * 0.37, 1.0)) + float(i) * PHI, span)
	var lane := _lane(i, 0.21)
	var mid := PackedVector2Array()
	var ends := PackedFloat32Array()
	for k in POINTS:
		var u := head - look.length * (1.0 - float(k) / float(POINTS - 1))
		mid.append(at(look, _from, _to, clampf(u, 0.0, 1.0), lane, float(i) * 2.4))
		ends.append(_ends(u))
	var side := (_to - _from).orthogonal().normalized()
	var c := look.tint_a if i % 2 == 0 else look.tint_b
	for h in look.hairs:
		_hair(mid, ends, side, c, i, h)


func _hair(mid: PackedVector2Array, ends: PackedFloat32Array, side: Vector2, c: Color, i: int, h: int) -> void:
	var r := fposmod(float(i * 7 + h) * PHI, 1.0)
	var ofs := (float(h) - float(look.hairs - 1) * 0.5) * look.hair_gap
	var skip := int(r * float(POINTS) * 0.45)  # 털마다 다른 데서 시작
	var pts := PackedVector2Array()
	var wide := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in range(skip, POINTS):
		var s := float(k - skip) / float(maxi(POINTS - 1 - skip, 1))
		pts.append(mid[k] + side * ofs * lerpf(1.7, 0.6, s))
		wide.append(look.width * (0.45 + 0.75 * r) * sin(PI * clampf(s * 0.92 + 0.04, 0.0, 1.0)))
		cols.append(Color(c, look.alpha * _a * ends[k] * (0.3 + 0.7 * s) * (0.55 + 0.45 * r)))
	_ink.ribbon(pts, wide, cols, float(i) * 71.0 + float(h) * 37.0)


## 모래·물보라: 길을 따라 길게 늘어져 옅게 끌려간다 (진하면 덩어리로 보인다). face = 그림의 머리가 보는 쪽 (왼쪽이 머리면 PI).
func _debris(tex: Texture2D, n: int, size: Vector2, ofs: float, face: float, a: float) -> void:
	if tex == null:
		return
	for i in n:
		var u := fposmod(_flow * 0.8 + float(i) / float(n) + ofs, 1.0)
		var lane := _lane(i, ofs)
		var p := at(look, _from, _to, u, lane, float(i) * 1.7)
		var q := at(look, _from, _to, minf(u + 0.03, 1.0), lane, float(i) * 1.7)
		draw_set_transform(p, (q - p).angle() + face, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-size * 0.5, size), false, Color(1, 1, 1, a * _a * _ends(u)))


## 나뭇조각: 구르며 튀며 끌려간다 (부는 동안만).
func _chips() -> void:
	if look.chips == null or look.chip_rects.is_empty() or not _strong:
		return
	for i in look.chip_count:
		var u := fposmod(_flow * (0.75 + 0.1 * (i % 3)) + float(i) * PHI, 1.0)
		var r := look.chip_rects[i % look.chip_rects.size()]
		var s := r.size * look.chip_size * (0.8 + 0.4 * fposmod(float(i) * 0.71, 1.0)) / maxf(r.size.x, r.size.y)
		var p := at(look, _from, _to, u, _lane(i, 0.4) * 0.8, float(i) * 2.9) - Vector2(0, 14.0 * absf(sin(_age * 9.0 + float(i))))
		draw_set_transform(p, _age * (6.0 + float(i % 3)) * (1.0 if i % 2 == 0 else -1.0), Vector2.ONE)
		draw_texture_rect_region(look.chips, Rect2(-s * 0.5, s), r, Color(1, 1, 1, _a * _ends(u)))


static func _ends(u: float) -> float:
	return clampf(u / 0.12, 0.0, 1.0) * clampf((1.0 - u) / 0.12, 0.0, 1.0)
