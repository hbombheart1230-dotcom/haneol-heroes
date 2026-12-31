class_name AxeSplitFx
extends Node2D
## 도끼가 가른 땅 (33, AxeSplitData): 도끼 붓 획 → 날이 닿은 끝에서 금이 쫙 (가장자리 번쩍) → 금 양옆에서 돌이 솟음 → 가라앉음. 그리기 한 번.
## 맞는 순간 노드(BossHitFx)의 자식이라 먼지 위에 그려진다. 자리는 전장 좌표로 붙든다. 난수는 VfxRng.

const SHADER := preload("res://shaders/axe_split.gdshader")
const STEPS := 8  ## 큰 금의 마디
const CENTER := 0.3  ## 가운데 이 몫 안에는 돌이 없다 (금이 보이게)

var data: AxeSplitData
var radius := 100.0
var more := false
var way := Vector2.RIGHT
var _at := Vector2.ZERO
var _t := 0.0
var _main: Array[Vector2] = []  # 큰 금의 점 (way 기준 x, y)
var _half: PackedFloat32Array = PackedFloat32Array()
var _sides: Array[Dictionary] = []  # {from, mid, to, w}
var _stones: Array[Dictionary] = []  # {at, r, rim, high, out, late}
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


static func make(d: AxeSplitData, at: Vector2, aim: Vector2, r: float, again: bool) -> AxeSplitFx:
	var fx := AxeSplitFx.new()
	fx.data = d
	fx.radius = r
	fx.way = aim.normalized() if aim != Vector2.ZERO else Vector2.RIGHT
	fx._at = at
	fx.more = again
	fx._plan()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("along", Vector2.RIGHT)
	fx.material = m
	return fx


func _plan() -> void:
	var long := radius * data.reach
	for i in STEPS + 1:
		var u := float(i) / STEPS * 2.0 - 1.0
		var jag := 0.0 if i == 0 or i == STEPS else (1.0 if i % 2 == 0 else -1.0) * VfxRng.range_f(0.03, 0.11) * radius
		_main.append(Vector2(u * long, jag))
		_half.append(maxf(_width_at(u) * VfxRng.range_f(0.85, 1.15), 1.0))
	var n := data.side_cracks.y if more else data.side_cracks.x
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := clampi(1 + int((i + 0.5) * (STEPS - 1) / n), 1, STEPS - 1)
		var from := _main[k]
		var dir := Vector2.from_angle(side * VfxRng.range_f(0.7, 1.25))
		var far := radius * VfxRng.range_f(0.34, 0.58)
		var mid := from + dir * far * 0.55 + dir.orthogonal() * VfxRng.range_f(-0.08, 0.08) * radius
		_sides.append({"from": from, "mid": mid, "to": _inside(from + dir * far), "w": _half[k] * 0.6})
	if more:  # 4단계: 곁금 하나가 크게 더 갈라짐
		var k := 3
		var from := _main[k]
		var mid := from + Vector2.from_angle(-0.7) * radius * data.fork * 0.55
		_sides.append({"from": from, "mid": mid, "to": _inside(mid + Vector2.from_angle(-0.3) * radius * data.fork * 0.45), "w": _half[k] * 0.75})
	var count := data.stones.y if more else data.stones.x
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := lerpf(CENTER, 0.86, VfxRng.f()) * (-1.0 if (i >> 1) % 2 == 0 else 1.0) * long
		var r := radius * lerpf(data.stone_r.x, data.stone_r.y, VfxRng.range_f(0.75, 1.0) if i % 3 == 0 else VfxRng.range_f(0.0, 0.3))
		var at := _on_main(x) + Vector2(0.0, side * (_width_at(x / long) + r * 0.7 + VfxRng.range_f(0.0, 0.05) * radius))
		var rim := PackedVector2Array()
		var corners := VfxRng.range_i(3, 5)
		for c in corners:
			rim.append(Vector2.from_angle(TAU * (c + VfxRng.range_f(-0.3, 0.3)) / corners) * VfxRng.range_f(0.65, 1.35))
		_stones.append({"at": _inside(at), "r": r, "rim": rim, "high": r * VfxRng.range_f(1.0, 2.2), "out": side * r * VfxRng.range_f(0.1, 0.5),
			"late": VfxRng.range_f(0.0, 0.04)})


## 큰 금의 반폭: 날이 닿은 끝(u −1)이 굵고 맞는 범위 끝(u 1)으로 갈수록 가늘다.
func _width_at(u: float) -> float:
	var k := clampf((u + 1.0) * 0.5, 0.0, 1.0)
	return radius * data.wide * lerpf(0.75, 1.0, clampf(k / 0.12, 0.0, 1.0)) * (1.0 - 0.9 * pow(k, 1.3))


func _inside(p: Vector2) -> Vector2:
	return p.limit_length(radius * data.over)


func _on_main(x: float) -> Vector2:
	for i in STEPS:
		if x <= _main[i + 1].x:
			return _main[i].lerp(_main[i + 1], clampf((x - _main[i].x) / maxf(_main[i + 1].x - _main[i].x, 0.01), 0.0, 1.0))
	return _main[STEPS]


func _ready() -> void:
	_hold()


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life:
		queue_free()
		return
	_hold()
	queue_redraw()


## 대장 몸의 자식 아래라 자리·색이 몸을 따라가지 않게.
func _hold() -> void:
	global_transform = Transform2D(0.0, _at)


func _screen(p: Vector2) -> Vector2:
	return p.rotated(way.angle())


func _draw() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
	(material as ShaderMaterial).set_shader_parameter("along", way)
	var fade := 1.0 - smoothstep(data.life * 0.68, data.life, _t)
	var head := lerpf(-1.0, 1.0, clampf(_t / maxf(data.cut, 0.001), 0.0, 1.0)) * radius * data.reach
	var flash := 1.0 - smoothstep(data.flash * 0.6, data.flash, _t)
	var open := 1.0
	if more:  # 4단계: 막판에 한 번 더 벌어짐
		var o := smoothstep(data.reopen_at, data.reopen_at + 0.05, _t)
		open = lerpf(1.0, data.reopen_wide, o)
		flash = maxf(flash, o * (1.0 - smoothstep(data.reopen_at + 0.05, data.reopen_at + 0.14, _t)))
	for lip: bool in [true, false]:
		var base := data.lip.lerp(data.flash_lip, flash) if lip else data.ink
		var col := Color(base, (lerpf(data.lip.a, 1.0, flash) if lip else 1.0) * fade)
		var up := Vector2(0.0, -2.5 - 4.0 * flash) if lip else Vector2.ZERO
		var k := (1.55 + 0.45 * flash if lip else 1.15) * open
		for i in STEPS:
			var a := _main[i]
			if a.x >= head:
				break
			var b := _main[i + 1]
			var cut := clampf((head - a.x) / maxf(b.x - a.x, 0.01), 0.0, 1.0)
			_strip(_screen(a) + up, _screen(a.lerp(b, cut)) + up, _half[i] * k, lerpf(_half[i], _half[i + 1], cut) * k, col)
		for s in _sides:
			if (s["from"] as Vector2).x > head:
				continue
			var w := float(s["w"]) * k
			_strip(_screen(s["from"]) + up, _screen(s["mid"]) + up, w, w * 0.6, col)
			_strip(_screen(s["mid"]) + up, _screen(s["to"]) + up, w * 0.6, 0.6, col)
	for s in _stones:
		_stone(s, fade)
	_swing()
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols, _uvs)


## 도끼가 지나간 굵은 붓 획 하나: 위에서 내려와 날이 닿은 끝에 꽂힘. 내려찍는 첫 순간만.
func _swing() -> void:
	var fade := 1.0 - smoothstep(data.flash * 0.8, data.swing_gone, _t)
	if fade <= 0.0:
		return
	var hit := _screen(_main[0].lerp(_main[STEPS], data.swing_in))
	var from := hit + Vector2(0.0, -radius * data.swing_high) - way * radius * 0.45
	var bend := hit + Vector2(0.0, -radius * data.swing_high * 0.69) + way * radius * 0.4
	var end := hit + way * radius * 0.2
	var aside := way.orthogonal() * radius * data.swing_side * (1.0 if way.orthogonal().x >= 0.0 else -1.0)
	from += aside * 0.8
	bend += aside
	end -= aside * 0.75  # 원을 비스듬히 가로질러 반대쪽 발 아래에 박힌다
	var head := clampf(0.55 + 0.45 * _t / maxf(data.swing_draw, 0.001), 0.0, 1.0)
	for core: bool in [false, true]:
		var col := Color(data.swing_edge if core else data.swing_body, (1.0 if core else data.swing_body.a) * fade)
		var thick := radius * data.swing_wide * (0.3 if core else 1.0)
		var shift := way.orthogonal() * radius * data.swing_wide * 0.45 if core else Vector2.ZERO
		var last := from + shift
		for i in STEPS:
			var u := head * (i + 1) / STEPS
			var p := from.lerp(bend, u).lerp(bend.lerp(end, u), u) + shift
			_strip(last, p, thick * sin(PI * pow(clampf(u - head / STEPS, 0.04, 0.9), data.swing_heavy)), thick * sin(PI * pow(clampf(u, 0.04, 0.9), data.swing_heavy)), col)
			last = p


## 띠 한 마디: 가운데 줄은 꽉 차고(UV.x 0) 양 끝은 갈필(1).
func _strip(a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	var v := _pts.size()
	_pts.append_array([a - n * wa, a, a + n * wa, b - n * wb, b, b + n * wb])
	for e: float in [1.0, 0.0, 1.0, 1.0, 0.0, 1.0]:
		_uvs.append(Vector2(e, 0.0))
		_cols.append(col)
	_idx.append_array([v, v + 1, v + 4, v, v + 4, v + 3, v + 1, v + 2, v + 5, v + 1, v + 5, v + 4])


## 돌 하나: 땅 그늘 → 거친 테 → 면마다 밝기가 다른 몸.
func _stone(s: Dictionary, fade: float) -> void:
	var t := _t - data.rise_at - float(s["late"])
	if t <= 0.0:
		return
	var settle := clampf((_t - data.settle_at) / 0.18, 0.0, 1.0)
	var up := float(s["high"]) * ease(clampf(t / 0.12, 0.0, 1.0), 0.35) * (1.0 - settle * settle)
	var r := float(s["r"]) * lerpf(0.5, 1.0, clampf(t / 0.06, 0.0, 1.0)) * (1.0 - 0.18 * settle)
	var base := _screen(s["at"] + Vector2(0.0, float(s["out"]) * clampf(t / 0.2, 0.0, 1.0)))
	var rim := s["rim"] as PackedVector2Array
	_fan(base + Vector2(0.0, r * 0.45), rim, r * 1.15, 0.45, Color(data.stone_shadow, data.stone_shadow.a * fade), Color(data.stone_shadow, data.stone_shadow.a * fade), 1.0)
	var at := base + Vector2(0.0, -up)
	_fan(at, rim, r * 1.42, 0.9, Color(data.stone_rim, fade), Color(data.stone_rim, fade), 1.0)
	_fan(at + Vector2(-r * 0.08, -r * 0.12), rim, r * 0.95, 0.85, Color(data.stone_light, fade), Color(data.stone_mid, fade), 0.0)


## 가운데에서 펼친 면들. 위를 보는 면은 lit, 나머지는 dim. edge = 바깥 꼭짓점의 갈필 몫.
func _fan(c: Vector2, rim: PackedVector2Array, r: float, flat: float, lit: Color, dim: Color, edge: float) -> void:
	for i in rim.size():
		var a := rim[i] * r
		var b := rim[(i + 1) % rim.size()] * r
		var col := lit if (a + b).y < -0.2 * r else dim.darkened(0.25 if (a + b).x > 0.6 * r else 0.0)
		var v := _pts.size()
		_pts.append_array([c, c + Vector2(a.x, a.y * flat), c + Vector2(b.x, b.y * flat)])
		_uvs.append_array([Vector2.ZERO, Vector2(edge, 0.0), Vector2(edge, 0.0)])
		_cols.append_array([col, col, col])
		_idx.append_array([v, v + 1, v + 2])
