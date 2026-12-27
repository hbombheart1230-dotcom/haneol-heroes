class_name FlowShards
extends Node2D
## 터짐에서 튀는 조각 (12-23): 하나하나 포물선으로 날아 바닥에서 튕기고 구르다 멈춘다. 불을 짧게 끌고, 땅엔 제 그림자.
## 그림 없이 세모들로 만들어 한 번에 그린다 (조각·꼬리·그림자 모두 그리기 한 번).

var d: FlowBurstData
## 늦게 튀는 초 (무기가 멈출 때).
var wait := 0.0
var _t := 0.0
## {dir, reach, up, size, spin, rr(꼭짓점 몫), spark}
var _bits: Array[Dictionary] = []


## spots = 함께 터지는 자리들 (이 마디에서 px): 여러 곳의 조각을 한 번에 그린다. 비우면 제자리 하나.
static func make(data: FlowBurstData, aim: Vector2, radius: float, spots: PackedVector2Array = [Vector2.ZERO]) -> FlowShards:
	var s := FlowShards.new()
	s.d = data
	var each := data.shards + data.sparks
	for i in each * spots.size():
		var rr := PackedFloat32Array()
		for j in 5:
			rr.append(VfxRng.range_f(0.6, 1.1))
		s._bits.append({"dir": aim.normalized().rotated((VfxRng.f() + VfxRng.f() + VfxRng.f() - 1.5) * 1.33 * data.spread),
			"reach": radius * VfxRng.range_f(data.reach.x, data.reach.y), "up": VfxRng.range_f(data.up.x, data.up.y),
			"size": VfxRng.range_f(data.shard_px.x, data.shard_px.y), "spin": VfxRng.range_f(-12.0, 12.0), "rr": rr, "spark": i % each >= data.shards, "from": spots[i / each]})
	return s


## 그 순간의 자리 (순수, 시험용): xy = 땅 위 자리, z = 높이.
static func at(b: Dictionary, data: FlowBurstData, t: float) -> Vector3:
	var g := (b["dir"] as Vector2) * float(b["reach"]) * (1.0 - exp(-t * 3.6))
	var up := float(b["up"])
	var land := 2.0 * up / data.gravity
	var z := up * t - 0.5 * data.gravity * t * t
	if t >= land:
		z = maxf(up * data.bounce * (t - land) - 0.5 * data.gravity * (t - land) * (t - land), 0.0)
	var from := b["from"] as Vector2
	return Vector3(from.x + g.x, from.y + g.y * 0.92, z)


func _process(delta: float) -> void:
	wait -= delta
	if wait > 0.0:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var fade := 1.0 - smoothstep(d.shard_life * 0.76, d.shard_life, _t)
	if fade <= 0.0 or wait > 0.0:
		return
	for b in _bits:
		if not b["spark"]:
			var g := at(b, d, _t)
			var s := float(b["size"])
			_poly(pts, cols, Vector2(g.x, g.y), Vector2(s * 0.8 * d.shard_long, s * 0.3), 0.0, b["rr"], Color(d.shard_dark, 0.4 * fade))
	var pal := d.palette
	for b in _bits:
		if _t < 0.5:
			_trail(pts, cols, b, pal)
	for b in _bits:
		var g := at(b, d, _t)
		var c := Vector2(g.x, g.y - g.z)
		if b["spark"]:
			if _t < 0.6:
				_poly(pts, cols, c, Vector2(3, 3), 0.0, b["rr"], Color(pal.core, fade))
			continue
		var ang := float(b["spin"]) * (1.0 - exp(-_t * 2.6))
		var s := float(b["size"])
		var tilt := Vector2(s, s * (0.45 + 0.55 * absf(cos(ang * 1.3))))
		if d.shard_long > 1.0:
			tilt = Vector2(s * d.shard_long, tilt.y / d.shard_long)
		_poly(pts, cols, c + Vector2(1.5, 3.0), tilt * 1.15, ang, b["rr"], Color(d.shard_dark, fade))  # 두께·먹 테
		_poly(pts, cols, c, tilt, ang, b["rr"], Color(d.shard_color, fade))
		_poly(pts, cols, c - Vector2(s * 0.12, s * 0.16), tilt * 0.55, ang, b["rr"], Color(d.shard_edge, 0.55 * fade))
	if pts.size() >= 3:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pts.size())), pts, cols)


## 불을 끌고 가는 짧은 꼬리: 지나온 자리를 따라 가늘어지는 띠.
func _trail(pts: PackedVector2Array, cols: PackedColorArray, b: Dictionary, pal: FlowPaletteData) -> void:
	const N := 7
	var w0 := 3.0 if b["spark"] else float(b["size"]) * 0.5
	var a0 := 0.92 * (1.0 - smoothstep(0.25, 0.5, _t))
	var last := Vector2.ZERO
	var side := Vector2.ZERO
	for j in N + 1:
		var u := float(j) / N
		var g := at(b, d, maxf(_t - d.trail_time * u, 0.0))
		var p := Vector2(g.x, g.y - g.z)
		if j > 0 and p.distance_to(last) > 0.05:
			var nrm := (last - p).orthogonal().normalized() * w0 * (1.0 - u)
			if side == Vector2.ZERO:
				side = nrm.normalized() * w0
			var c0 := Color(pal.core.lerp(pal.body, (j - 1.0) / N), a0 * (1.0 - (j - 1.0) / N))
			var c1 := Color(pal.core.lerp(pal.body, u), a0 * (1.0 - u))
			pts.append_array([last + side, last - side, p + nrm, last - side, p - nrm, p + nrm])
			cols.append_array([c0, c0, c1, c0, c1, c1])
			side = nrm
		last = p


static func _poly(pts: PackedVector2Array, cols: PackedColorArray, c: Vector2, r: Vector2, ang: float, rr: PackedFloat32Array, col: Color) -> void:
	for i in rr.size():
		var j := (i + 1) % rr.size()
		pts.append_array([c, c + Vector2.from_angle(ang + TAU * i / rr.size()) * r * rr[i], c + Vector2.from_angle(ang + TAU * j / rr.size()) * r * rr[j]])
		cols.append_array([col, col, col])
