class_name SaCanvasFormFx
extends Node2D
## 화폭 변형 그림 (32). 모두 있는 붓 획 한 장(SaBrushBatch.STROKE: 뾰족한 끝과 말린 꼬리)을 휜 길에 편 것, 그리기 한 번, 적 아래 층.
## 풀림(unroll): 안으로 감긴 먹이 반대로 돌며 긴 가닥들로 바깥까지 풀려 나간다.
## 감아 조임(clamp_on): 풀림의 정반대. 같은 획 셋이 가장 센 적의 둘레에서 사이를 띄우고 나타나 돌수록 좁게 감겨 들고, 다 감긴 순간 비틀리며 죄었다가 아래로 번져 꺼진다.

const INKS: Array[Color] = [SaBrushBatch.INK, SaBrushBatch.VIOLET, SaBrushBatch.LIGHT]
const ARMS: Array[Vector2] = [Vector2(0.1, 1.0), Vector2(1.45, 0.86), Vector2(2.5, 1.0), Vector2(3.85, 0.9), Vector2(5.05, 0.98)]  ## 자리 각, 닿는 몫 (고르지 않게)
const TURN := 2.2       ## 가닥이 바깥까지 도는 각
const DRY := 0.4
const COILS := 3
const WIDE: Array[float] = [110.0, 24.0, -12.0]  ## 감는 반지름: 적 몸 끝에서 (나타날 때, 둘째로 맞을 때, 다 조였을 때)
const ROUND := 4.2      ## 조이는 동안 도는 각 (한 바퀴의 3분의 2)
const TWIST := 0.9      ## 다 조인 순간 마저 비틀리는 각
const SPAN := 1.5       ## 획 하나가 덮는 각 (셋 사이가 뜬다)
const FLAT := Vector2(1.0, 0.72)
const FOOT := 0.75      ## 감는 가운데는 발치 쪽 (맞는 반경의 몫만큼 아래)

var reach := 0.0
var half := 0.0
var spot: FoeSpot       ## 조이는 자리 (피해와 같은 것)
var _spin := 0.0
var _t := 0.0
var _low: Node2D
var _top: Node2D  ## 마지막 조임의 앞쪽 획 하나 (다리 앞, 0.1초)


static func unroll(ctx: SkillContext, at: Vector2, p_reach: float) -> SaCanvasFormFx:
	var n := _make(ctx, at)
	if n:
		n.reach = p_reach
		n._spin = VfxRng.range_f(0.0, TAU)
	return n


static func clamp_on(ctx: SkillContext, p_spot: FoeSpot) -> SaCanvasFormFx:
	var n := _make(ctx, p_spot.at)
	if n:
		n.spot = p_spot
		n.half = p_spot.half
		n._spin = VfxRng.range_f(0.0, TAU)
		n._top = Node2D.new()
		n._top.z_index = 6
		n.add_child(n._top)
		n._top.draw.connect(n._paint_front)
	return n


static func _make(ctx: SkillContext, at: Vector2) -> SaCanvasFormFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaCanvasFormFx.new()
	ctx.add_to_world(n, at)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._paint)
	return n


func _process(delta: float) -> void:
	_t += delta
	if spot and _t <= CanvasForms.BEATS[-1]:
		global_position = spot.at
	if _t >= life():
		queue_free()
		return
	_low.queue_redraw()
	if _top:
		_top.queue_redraw()


func life() -> float:
	return (CanvasForms.BEATS[-1] if half > 0.0 else CanvasForms.SPREAD) + DRY + 0.1


func _paint() -> void:
	var b := SaBrushBatch.new()
	if half > 0.0:
		_paint_screen(b)
	else:
		_paint_arms(b)
	b.flush(_low, SaBrushBatch.STROKE)


## 풀리는 가닥: 뾰족한 끝이 앞장서 바깥으로 돌아 나가고, 다 나가면 꼬리부터 마른다.
func _paint_arms(b: SaBrushBatch) -> void:
	var dry := clampf((_t - CanvasForms.SPREAD) / DRY, 0.0, 1.0)
	var out := CanvasForms.front(_t / CanvasForms.SPREAD)
	for layer in 3:
		for i in ARMS.size():
			var far := reach * ARMS[i].y
			var way := PackedVector2Array()
			for j in 19:
				var u := j / 18.0
				way.append(Vector2.from_angle(_spin + ARMS[i].x - TURN * u) * lerpf(reach * 0.12, far, u))
			b.ribbon(way, reach * [0.8, 0.6, 0.2][layer], Color(INKS[layer], (1.0 - dry * dry) * [1.0, 0.9, 0.8][layer]), maxf(out - 0.95, dry * 0.6), out)


## 감는 반지름 (px): 맞을 때마다의 좁기를 지나 멈추지 않고 줄어든다.
func coil(t: float) -> float:
	var b := CanvasForms.BEATS
	if t < b[1]:
		return half + lerpf(WIDE[0], WIDE[1], pow(clampf(t / b[1], 0.0, 1.0), 1.4))
	return half + lerpf(WIDE[1], WIDE[2], pow(clampf((t - b[1]) / (b[2] - b[1]), 0.0, 1.0), 2.0))


func _paint_screen(b: SaBrushBatch) -> void:
	for layer in 3:
		for i in COILS:
			_stroke(b, i, layer)


func _paint_front() -> void:
	var last := CanvasForms.BEATS[-1]
	if _t < last - 0.05 or _t > last + 0.05:
		return
	var b := SaBrushBatch.new()
	var best := 0
	for i in COILS:  # 가장 앞(아래)을 지나는 획
		if sin(_turn(i) - SPAN * 0.5) > sin(_turn(best) - SPAN * 0.5):
			best = i
	for layer in 3:
		_stroke(b, best, layer, 0.55)
	b.flush(_top, SaBrushBatch.STROKE)


## 획 i의 앞끝이 있는 각.
func _turn(i: int) -> float:
	var last := CanvasForms.BEATS[-1]
	return _spin + TAU * i / COILS + ROUND * pow(minf(_t / last, 1.0), 1.25) + TWIST * sqrt(clampf((_t - last) / 0.09, 0.0, 1.0))


## 감기는 획 하나: 뾰족한 끝이 안쪽에서 앞장서고 꼬리는 바깥에 끌린다.
func _stroke(b: SaBrushBatch, i: int, layer: int, thin: float = 1.0) -> void:
	var last := CanvasForms.BEATS[-1]
	var dry := clampf((_t - last - 0.12) / DRY, 0.0, 1.0)
	var pinch := clampf(1.0 - absf(_t - last - 0.03) / 0.09, 0.0, 1.0)
	var r := coil(_t)
	var head := _turn(i)
	var way := PackedVector2Array()
	for j in 15:
		var u := j / 14.0
		way.append(Vector2.from_angle(head - SPAN * (1.0 - u)) * FLAT * r * (1.0 + 0.55 * (1.0 - u)) + Vector2(0, half * FOOT + 55.0 * dry * (0.5 + 0.5 * u)))
	var thick: float = minf(130.0, r * 1.15) * (1.0 + 0.4 * pinch) * [1.0, 0.72, 0.25][layer] * thin
	var a: float = (1.0 - dry) * [1.0, 0.92, 0.8][layer]
	b.ribbon(way, thick, Color(INKS[layer], a), dry * 0.5, clampf(_t / 0.16, 0.0, 1.0))
