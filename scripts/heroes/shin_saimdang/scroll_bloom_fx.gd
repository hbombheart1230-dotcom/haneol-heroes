class_name ScrollBloomFx
extends Node2D
## 짝패 '피어난 그림' (32, 메인 12-26): 닫힌 화폭의 먹이 걷히며 그 자리에 큰 매화 한 송이가 붓으로 그려진다. 먹 테가 돌고, 분홍이 안에서 번지고, 꽃잎 다섯이 바깥으로 터져 가둔 적을 훑는다.
## 꽃은 하나뿐이고 몸 아래 층. 적에게는 짧은 분홍 획 하나와 작은 꽃잎 둘만 (적마다 꽃을 붙이지 않는다: 떼에서 도장이 빽빽했다).
## 새 그림 없음, 늘인 그림도 없음: 꽃은 붓 결(SaBrushBatch.STREAK)로 그린 획과 고른 칠이라 그리기 한 번. 적 위의 획·꽃잎이 둘.

const INK_ON := 0.12   ## 먹 테가 도는 초
const WASH := 0.05     ## 분홍이 번지기 시작하는 초
const WASH_ON := 0.14
const OPEN := 0.24     ## 꽃잎이 터지기 시작하는 초
const BURST := 0.36
const SIZE := 0.7      ## 꽃의 반지름 (화폭 반경의 몫)
const FLY := 0.62      ## 꽃잎이 날아가는 길이 (꽃 반지름의 몫)
const DEEP := Color(0.9, 0.34, 0.55)
const PALE := Color(1.0, 0.83, 0.88)
const VEIN := Color(0.86, 0.25, 0.47)
const GOLD := Color(0.98, 0.78, 0.26)
const FLAT := Rect2(0.045, 0.32, 0.08, 0.1)  ## 붓 결 그림에서 고르게 흰 자리 (칠)
const VEINS: Array[float] = [-0.5, -0.12, 0.3, 0.62]
const WIPES: Array[Vector3] = [Vector3(-0.58, 0.2, 0.34), Vector3(0.05, 0.26, 0.42), Vector3(0.6, 0.17, 0.3)]  ## 갈필 자국: 옆 자리, 굵기, 시작
const ROWS := 6
const COLS := 5
const MARK := 0.2      ## 적 위의 획이 머무는 초

var r := 200.0
var _t := 0.0
var _turn := 0.0
var _petals: Array[Vector3] = []  ## 각, 길이의 몫, 휨 (고르지 않게)
var _marks: Array[Dictionary] = []  ## {ref 적, at, late, dir, size, bits 꽃잎마다 [각, 거리]}
var _low: Node2D
var _bits: Node2D


## late(적) = 그 적이 맞는 때 (꽃이 그려지기 시작하고부터의 초).
static func start(ctx: SkillContext, center: Vector2, canvas_r: float, foes: Array[Enemy], late: Callable) -> ScrollBloomFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := ScrollBloomFx.new()
	n.r = canvas_r * SIZE
	n.z_index = 6  # 획과 작은 꽃잎은 적 위 (꽃은 _low, 몸 아래)
	n._turn = VfxRng.range_f(-0.2, 0.2)
	for i in 5:
		n._petals.append(Vector3(-PI * 0.5 + TAU * i / 5.0 + VfxRng.range_f(-0.06, 0.06), VfxRng.range_f(0.93, 1.05), VfxRng.range_f(-0.06, 0.06)))
	for en in foes:
		var away := en.global_position - center
		var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.UP
		n._marks.append({"ref": weakref(en), "at": away, "late": float(late.call(en)), "dir": dir.rotated(VfxRng.range_f(-0.35, 0.35)),
			"size": 104.0 if StrongestFoe.rank(en) >= 2 else VfxRng.range_f(54.0, 72.0),
			"bits": [[VfxRng.range_f(-0.7, -0.2), VfxRng.range_f(0.6, 1.0)], [VfxRng.range_f(0.2, 0.7), VfxRng.range_f(0.6, 1.0)]]})
	ctx.add_to_world(n, center)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	SaBrushBatch.above_pools(n)
	n._low.draw.connect(n._paint)
	n._bits = Node2D.new()
	n.add_child(n._bits)
	n._bits.draw.connect(n._paint_bits)
	return n


func life() -> float:
	var last := OPEN + BURST
	for m in _marks:
		last = maxf(last, float(m["late"]) + MARK + 0.15)
	return last


func _process(delta: float) -> void:
	_t += delta
	for m in _marks:  # 맞는 순간까지는 적을 따라간다
		var en := (m["ref"] as WeakRef).get_ref() as Enemy
		if en and _t <= float(m["late"]):
			m["at"] = en.global_position - global_position
	if _t >= life():
		queue_free()
	_low.queue_redraw()
	_bits.queue_redraw()
	queue_redraw()


## 꽃잎 하나의 자리: s = 밑동 0 → 끝 1, w = 옆 -1 → 1. 밑동은 좁고 끝은 둥글다 (매화). 순수 계산.
static func petal_at(big: float, p: Vector3, s: float, w: float) -> Vector2:
	var half := 0.47 * big * p.y * pow(sin(pow(s, 1.25) * PI * 0.74 + 0.12), 0.85)
	return Vector2((0.07 + 0.93 * s * (1.0 - 0.24 * w * w)) * big * p.y, w * half + p.z * big * s * s).rotated(p.x)


func _paint() -> void:
	var gone := clampf((_t - OPEN) / BURST, 0.0, 1.0)
	if gone >= 1.0:
		return
	var out := 1.0 - (1.0 - gone) * (1.0 - gone)
	var b := SaBrushBatch.new()
	for i in _petals.size():
		var p := _petals[i]
		p.x += _turn
		var late := i * 0.012
		_petal(b, p, Vector2.from_angle(p.x) * r * FLY * out, clampf((_t - late) / INK_ON, 0.0, 1.0),
			clampf((_t - WASH - late) / WASH_ON, 0.0, 1.0), gone, out)
	_stamens(b, gone)
	b.flush(_low, SaBrushBatch.STREAK)


func _petal(b: SaBrushBatch, p: Vector3, fly: Vector2, ink: float, fill: float, gone: float, out: float) -> void:
	p.x += 0.3 * out  # 돌며 날아간다
	var thin := 1.0 - 0.45 * out
	if fill > 0.0:
		var base := b.pts.size()
		for i in ROWS + 1:
			var s := float(i) / ROWS
			var a := clampf((fill * 1.35 - s) / 0.35, 0.0, 1.0) * 0.95 * (1.0 - pow(gone, 1.5)) * clampf((s - gone * 0.75) / 0.25 + 1.0 - gone, 0.0, 1.0)
			for j in COLS + 1:
				var w := 2.0 * j / COLS - 1.0
				b.pts.append(petal_at(r, p, s, w * thin) + fly)
				b.uvs.append(FLAT.position + FLAT.size * Vector2(float(j) / COLS, s))
				b.cols.append(Color(DEEP.lerp(PALE, pow(minf(s * 1.25, 1.0), 0.7) * (1.0 - 0.18 * absf(w * w * w))), a))
				if i < ROWS and j < COLS:
					var q := base + i * (COLS + 1) + j
					b.idx.append_array([q, q + 1, q + COLS + 1, q + 1, q + COLS + 2, q + COLS + 1])
		for q in WIPES:  # 꽃잎 끝으로 갈라지는 마른 붓 자국 (매끈한 칠로 보이지 않게)
			b.ribbon(_edge(p, fly, q.x * thin, q.z, 0.98, 5), r * q.y, Color(1.0, 0.95, 0.96, 0.5 * (1.0 - gone)), 0.0, fill)
			b.ribbon(_edge(p, fly, (q.x + 0.2) * thin, 0.12, q.z + 0.4, 5), r * q.y * 0.7, Color(DEEP, 0.4 * (1.0 - gone)), 0.0, fill)
		for w0 in VEINS:  # 밑동에서 뻗는 짙은 결
			b.ribbon(_edge(p, fly, w0 * thin, 0.08, 0.72, 5), r * 0.045, Color(VEIN, 0.55 * (1.0 - gone)), 0.0, minf(fill * 1.2, 1.0))
	var dark := 1.0 - minf(gone * 2.2, 1.0)
	if ink > 0.0 and dark > 0.0:  # 먹 테: 양옆에서 끝으로 두 획
		for side: float in [-1.0, 1.0]:
			var way := _edge(p, fly, side * thin, 0.3, 1.0, 9)
			for w: float in [0.7, 0.35, 0.0]:
				way.append(petal_at(r, p, 1.0, side * w * thin) + fly)
			b.ribbon(way, r * (0.085 if side > 0.0 else 0.1), Color(SaBrushBatch.INK, dark), 0.0, ink, side < 0.0)  # 한 획은 밑동이, 한 획은 끝이 굵다


func _edge(p: Vector3, fly: Vector2, w: float, from: float, to: float, n: int) -> PackedVector2Array:
	var way := PackedVector2Array()
	for i in n + 1:
		way.append(petal_at(r, p, lerpf(from, to, float(i) / n), w) + fly)
	return way


## 금빛 수술: 가는 획 아홉과 그 끝의 점.
func _stamens(b: SaBrushBatch, gone: float) -> void:
	var k := clampf((_t - OPEN * 0.5) / 0.08, 0.0, 1.0) * (1.0 + gone)
	var a := 1.0 - minf(gone / 0.6, 1.0)
	if k <= 0.0 or a <= 0.0:
		return
	for i in 9:
		var dir := Vector2.from_angle(TAU * i / 9.0 + 0.2 * sin(i * 5.0) + _turn)
		var tip := dir * r * (0.24 + 0.07 * sin(i * 3.3)) * k
		b.ribbon(PackedVector2Array([tip * 0.15, tip * 0.6, tip]), r * 0.028, Color(GOLD, a))
		b.ribbon(PackedVector2Array([tip, tip + dir * r * 0.05]), r * 0.05, Color(GOLD.lightened(0.3), a))


## 적 위: 꽃잎이 훑고 간 짧은 분홍 획.
func _draw() -> void:
	var b := SaBrushBatch.new()
	for m in _marks:
		var age := _t - float(m["late"])
		if age <= 0.0 or age >= MARK:
			continue
		var k := age / MARK
		var go: Vector2 = (m["dir"] as Vector2) * float(m["size"])
		var at: Vector2 = (m["at"] as Vector2) + Vector2(0.0, -26.0)
		var way := SaBrushBatch.arc(at - go * 0.6, at + go * 0.6, 0.14, 7)
		var from := clampf(k * 1.6 - 0.7, 0.0, 0.9)
		var to := minf(k * 4.0, 1.0)
		_slash(b, way, float(m["size"]) * 0.15, Color(VEIN, 1.0 - k * k), from, to)
		_slash(b, way, float(m["size"]) * 0.06, Color(PALE, 1.0 - k * k), from, to)
	b.flush(self, SaBrushBatch.STREAK)


## 두 끝이 뾰족한 획 (가운데가 가장 굵다).
static func _slash(b: SaBrushBatch, way: PackedVector2Array, wide: float, c: Color, from: float, to: float) -> void:
	var base := b.pts.size()
	for i in 9:
		var u := i / 8.0
		var at := SaBrushBatch.along(way, lerpf(from, to, u))
		var side := (SaBrushBatch.along(way, lerpf(from, to, minf(u + 0.06, 1.0))) - SaBrushBatch.along(way, lerpf(from, to, maxf(u - 0.06, 0.0)))).orthogonal().normalized()
		for w: float in [-0.5, 0.5]:
			b.pts.append(at + side * wide * w * pow(maxf(sin(u * PI), 0.0), 0.8))
			b.uvs.append(FLAT.get_center() + FLAT.size * Vector2(w, 0.0))
			b.cols.append(c)
		if i > 0:
			var j := base + i * 2
			b.idx.append_array([j - 2, j - 1, j, j - 1, j + 1, j])


func _paint_bits() -> void:
	var b := SaBrushBatch.new()
	for m in _marks:
		var k := (_t - float(m["late"])) / (MARK + 0.15)
		if k <= 0.0 or k >= 1.0:
			continue
		for q: Array in m["bits"]:
			var go: Vector2 = (m["dir"] as Vector2).rotated(q[0])
			b.piece((m["at"] as Vector2) + Vector2(0.0, -26.0) + go * float(m["size"]) * (0.2 + float(q[1]) * (1.0 - (1.0 - k) * (1.0 - k))),
				Vector2(30.0, 21.0), go.angle() + k * 3.0, Color(SaPlumBrush.PINK, 1.0 - k * k))
	b.flush(_bits, SaPlumBrush.PETAL)
