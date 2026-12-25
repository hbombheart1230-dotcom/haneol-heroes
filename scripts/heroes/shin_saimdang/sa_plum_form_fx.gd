class_name SaPlumFormFx
extends Node2D
## 매화 변형 그림 (32). 있는 붓 획(가지)과 꽃잎 한 장으로 그때그때 그려 낸다.
## 튐(leap): 가지가 적에서 적으로 그어지고, 닿은 적 뒤에서 다섯 꽃잎이 벌어진다. 꽃잎은 다음 적으로 떠난다. 모두 적 아래 층.
## 꽃비(rain): 먹 가지가 가장 센 적 위로 휘어 뻗고, 둘레의 꽃잎이 그 위로 모여 비스듬히 쏟아진다. 몸 앞으로 지나는 꽃잎은 아래 층, 옆으로 지나는 것만 위층.

const PETAL := preload("res://assets/vfx/plum_petal.png")
const PINK := Color(1.9, 1.45, 1.65)
const PALE := Color(2.3, 2.0, 2.1)
const BARK := Color(0.2, 0.09, 0.17)
const FLOWER := 118.0
const DRY := 0.45
const FALL := 0.34         ## 꽃잎 하나가 떨어지는 초
const TALL := 330.0
const LEAN := 150.0        ## 비가 비껴 드는 px
const DROPS := 84

var _hops: Array = []      ## [길, 갈 자리, 몇 번째, 처음 각]
var _drops: Array = []     ## [떨어지기 시작, 옆 자리, 멈추는 높이, 도는 각, 크기]
var _from := PackedVector2Array()
var spot: FoeSpot
var _t := 0.0
var _bark: Node2D
var _low: Node2D


static func leap(ctx: SkillContext, center: Vector2, hops: Array) -> SaPlumFormFx:
	var n := _make(ctx, center)
	if n == null:
		return null
	for h: Array in hops:
		var a: Vector2 = h[0]
		var b: Vector2 = (h[1] as Enemy).global_position + Vector2(0, -26)
		if int(h[2]) > 0:
			a += Vector2(0, -26)
		n._hops.append([SaBrushBatch.arc(a - center, b - center, VfxRng.range_f(0.14, 0.24) * (1.0 if n._hops.size() % 2 == 0 else -1.0)), b - center, int(h[2]), VfxRng.range_f(0.0, TAU)])
	return n


static func rain(ctx: SkillContext, p_spot: FoeSpot, center: Vector2) -> SaPlumFormFx:
	var n := _make(ctx, p_spot.at)
	if n == null:
		return null
	n.spot = p_spot
	for i in DROPS:
		var side := VfxRng.range_f(-1.0, 1.0)
		n._drops.append([PlumForms.RAIN[0] - FALL + (PlumForms.RAIN[-1] - PlumForms.RAIN[0]) * i / float(DROPS), side * (p_spot.half + 34.0), VfxRng.range_f(-14.0, 26.0) * (1.0 - absf(side)), VfxRng.range_f(0.0, TAU), VfxRng.range_f(0.75, 1.2)])
	for i in 26:
		n._from.append(center - n.global_position + Vector2.from_angle(TAU * i / 26.0) * VfxRng.range_f(170.0, 320.0))
	return n


static func _make(ctx: SkillContext, at: Vector2) -> SaPlumFormFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaPlumFormFx.new()
	ctx.add_to_world(n, at)
	n.z_index = 6
	n._bark = Node2D.new()
	n._low = Node2D.new()
	for c: Node2D in [n._bark, n._low]:  # 가지가 먼저, 꽃잎이 그 위 (둘 다 적 아래)
		n.add_child(c)
		SaBrushBatch.under(c)
	n._bark.draw.connect(n._paint_bark)
	n._low.draw.connect(n._paint_low)
	return n


func _process(delta: float) -> void:
	_t += delta
	if spot and _t <= PlumForms.RAIN[-1]:
		global_position = spot.at
	if _t >= life():
		queue_free()
		return
	for c: CanvasItem in [self, _bark, _low]:
		c.queue_redraw()


func life() -> float:
	return (PlumForms.RAIN[-1] if spot else PlumForms.HOP * (PlumForms.HOPS + 1)) + DRY + 0.15


func _dry() -> float:
	return clampf((_t - life() + DRY) / DRY, 0.0, 1.0)


func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	var a := 1.0 - _dry()
	if spot:  # 적 위로 휘어 뻗는 큰 가지와 곁가지
		for row: Array in [[Vector2(spot.half + 70.0, 40.0), Vector2(-70.0, -TALL), -0.34, 150.0, 0.0], [Vector2(spot.half + 40.0, -170.0), Vector2(LEAN + 60.0, -TALL - 10.0), 0.2, 84.0, 0.12]]:
			var k := clampf((_t - float(row[4])) / 0.24, 0.0, 1.0)
			b.ribbon(SaBrushBatch.arc(row[0], row[1], row[2]), row[3], Color(BARK, a), _dry() * 0.6, sqrt(k), true)
	for h: Array in _hops:
		var k := clampf((_t - PlumForms.HOP * float(h[2])) / PlumForms.HOP, 0.0, 1.0)
		if k > 0.0:
			b.ribbon(h[0], 74.0 - 8.0 * float(h[2]), Color(BARK, a), _dry() * 0.6, k, true)
	b.flush(_bark, SaBrushBatch.STROKE)


func _paint_low() -> void:
	var b := SaBrushBatch.new()
	for h: Array in _hops:
		_bloom(b, h[1], _t - PlumForms.HOP * (float(h[2]) + 1.0), h[3], FLOWER)
	if spot:
		_gather(b)
		_fall(b, true)
	b.flush(_low, PETAL)


## 꽃 하나: 꽃잎 다섯이 벌어지고(age 0~0.12), 끝에서 바깥으로 흩어진다.
func _bloom(b: SaBrushBatch, at: Vector2, age: float, turn: float, size: float) -> void:
	if age <= 0.0:
		return
	var open := clampf(age / 0.12, 0.0, 1.0)
	open = 1.0 + 0.25 * sin(open * PI) if open < 1.0 else 1.0
	var pop := minf(age / 0.1, 1.0)
	var gone := _dry()
	for i in 5:
		var way := turn + TAU * i / 5.0
		var d := Vector2.from_angle(way)
		b.piece(at + d * size * (0.27 * open * pop + 0.7 * gone), Vector2(0.62, 0.52) * size * pop * open, way + gone * 2.0, Color(PINK if i % 2 == 0 else PALE, 1.0 - gone))


## 둘레의 꽃잎이 가지 위로 모여든다.
func _gather(b: SaBrushBatch) -> void:
	for i in _from.size():
		var k := (_t - 0.004 * i) / 0.34
		if k <= 0.0 or k >= 1.0:
			continue
		var top := Vector2(LEAN * 0.6, -TALL)
		var way := SaBrushBatch.arc(_from[i], top, 0.25)
		b.piece(SaBrushBatch.along(way, k * k), Vector2(1.0, 0.7) * 46.0, k * 7.0 + i, Color(PINK, 1.0))


## 쏟아지는 꽃잎. behind = 몸 앞을 지날 것 (아래 층에 그려 몸을 덮지 않는다), 아니면 옆으로 지나는 것.
func _fall(b: SaBrushBatch, behind: bool) -> void:
	var tilt := Vector2(-LEAN, TALL).angle()
	for d: Array in _drops:
		var k := (_t - float(d[0])) / FALL
		var side: float = d[1]
		if k <= 0.0 or (absf(side) < spot.half * 0.9) != behind:
			continue
		var land := Vector2(side, float(d[2]))
		var size := 44.0 * float(d[4])
		if k < 1.0:  # 떨어지는 동안은 비낀 쪽으로 길쭉하다
			b.piece(land + Vector2(LEAN, -TALL) * (1.0 - k), Vector2(1.5, 0.6) * size, tilt, Color(PALE, minf(k * 5.0, 1.0)))
		else:  # 발치에 떨어져 쌓였다가 마지막에 바깥으로 흩어진다
			var off := clampf((_t - PlumForms.RAIN[-1]) / DRY, 0.0, 1.0)
			b.piece(land + Vector2(side, -30.0).normalized() * 130.0 * sqrt(off), Vector2(1.0, 0.65) * size * 0.8, float(d[3]) + off * 3.0, Color(PINK, 1.0 - off))


func _draw() -> void:
	if spot == null:
		return
	var b := SaBrushBatch.new()
	_fall(b, false)
	b.flush(self, PETAL)
