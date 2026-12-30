class_name SaInkThrowFx
extends Node2D
## 발묵 변형 그림 (32).
## 흩뿌린 먹(spatter): 붓을 털듯 가늘고 긴 획 일곱이 사방으로 조금씩 휘며 뻗고, 닿는 순간 끝에서 가던 쪽으로 먹이 튄다. 그 끝에서 또 한 번 바깥으로 이어 뻗으며 앞의 획은 뿌리부터 마른다. 획의 결은 발묵의 붓길(SaInkPathFx)과 같다.
## 터지는 먹(burst): 먹 줄기들이 가장 센 적의 둘레 사방에서 뻗어 오고, 터지기 SUCK초 전부터 눈에 보이게 발밑으로 빨려 든 뒤 한 번에 꽃처럼 솟구친다.
## 모두 몸 아래 층 (얼룩 한 번 · 획 한 번). 그림만 — 피해는 InkForms가 같은 때에.

const FLY := 0.32
const BOOM := 0.4   ## 솟구쳐 터지는 때
const SUCK := 0.12  ## 빨려 드는 동안 (터지기 바로 전)
const FAR := 235.0  ## 먹 줄기가 떠나는 거리
const LOCK := 0.24  ## 터질 자리가 정해지는 때 (터지기 0.16초 전). 그 뒤로 적이 떠나면 빗나간다
const WIDTHS: Array[float] = [1.0, 0.74, 1.12, 0.84, 1.06, 0.7, 0.92]  ## 흩뿌린 획마다의 굵기 몫 (고르면 바퀴살 같다)
const BENDS: Array[float] = [0.15, -0.07, 0.05, -0.17, 0.1, -0.05, 0.13]  ## 획마다 휘는 몫: 손목으로 턴 자국은 똑같이 곧지 않다
## 짙은 붓털 셋: 가운데에서 옆으로 (굵기의 몫), 굵기, 끝나는 자리. 끝이 저마다 달라 창끝처럼 모이지 않고 갈라진 붓끝이 된다
const HAIRS := [[-0.2, 0.34, 0.84], [0.04, 0.4, 1.0], [0.24, 0.24, 0.92]]
const GATHER := 60.0  ## 모여드는 줄기의 굵기
const PETAL := 86.0   ## 솟구치는 획의 굵기
const LONG: Array[float] = [1.0, 0.8, 1.05, 0.9, 1.0, 0.86, 0.94]  ## 솟구치는 획마다의 길이 몫
const PASS := 0.25  ## 획 하나가 안쪽부터 바깥으로 마르는 초 (앞의 획은 다음 획이 이어받은 뒤)
const THROWN := 0.15  ## 흩뿌린 획이 마르는 초: 터지는 먹보다 빨리 걷혀 끝토막이 덩어리로 남지 않는다 (37)
const SPLASH := 0.16 ## 닿은 끝에서 먹이 튀어 벌어지는 초
const TIP_BACK := 0.35  ## 튄 먹의 가운데를 획 끝에서 이만큼 (굵기의 몫) 당긴다: 튄 먹의 끝이 맞는 띠의 끝을 넘지 않게
const HOLD := 0.04   ## 흩뿌린 획이 닿은 뒤 마르기 전까지: 멈춰 서 있지 않게 바로 이어서
const BLOOM := 0.32  ## 솟구친 꽃이 서 있는 초
const DRY := 0.35    ## 바닥 얼룩이 옅어지는 초
const LAG := [0.45, 0.62, 0.6, 0.8, 1.25]  ## 마르는 차례 (작을수록 먼저): 몸, 보라 속, 붓털 셋 — 넓은 몸이 먼저 걷히고 가는 붓털이 끝으로 갈수록 남아 안쪽 끝이 뭉툭하지 않다
const ROOT := [0.55, 0.42, 0.18, 0.3, 0.12]  ## 이어 뻗는 획·모여드는 줄기의 떠난 쪽이 스며 나오는 몫 (같은 차례): 시작도 저마다 달라 네모지게 끊기지 않는다
const PAPER := Color(0.93, 0.88, 0.84, 0.95)  ## 솟구친 획 둘레의 가는 한지빛: 어두운 바닥에서도 어디까지 터졌나 읽히게 (38)
const EDGE := 11.0  ## 그 폭 (양쪽 합 px, 39: 7 → 11 노량에서 흐리던 것)
const CORE := 0.52  ## 획 속 보라의 폭 (굵기의 몫)
const PETAL_CORE := 0.66  ## 솟구친 꽃잎은 더 넓게: 먹빛 몸은 어두운 바닥에 묻힌다 (39)
const HEART := Color(0.4, 0.22, 0.56)  ## 획 속의 보라 (가운데 절반). 먹빛은 가장자리와 끝에만

var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var focus := false
var foe: Node2D
var home := Vector2.ZERO
var tall := 210.0
var _t := 0.0
var _end := 0.0
var _hold := HOLD
var _low: Node2D
var _flow: Node2D


## drops = InkForms.drops_of (세계 좌표).
static func spatter(ctx: SkillContext, at: Vector2, drops: Array) -> SaInkThrowFx:
	var n := _make(ctx, at)
	if n == null:
		return null
	for d: Array in drops:
		var i := n.ways.size()
		n._add(SaBrushBatch.arc((d[0] as Vector2) - at, (d[1] as Vector2) - at, BENDS[i % BENDS.size()], 8), d[2], float(d[3]) * WIDTHS[i % WIDTHS.size()], FLY)
	return n


## half = 적 몸 반지름.
static func burst(ctx: SkillContext, p_foe: Node2D, half: float, p_tall: float, p_home: Vector2) -> SaInkThrowFx:
	var at := p_foe.global_position
	var n := _make(ctx, at)
	if n == null:
		return null
	n.focus = true
	n._hold = BLOOM
	n._low.material = null  # 얼룩은 옅어지는 그대로
	n.foe = p_foe
	n.home = p_home
	n.tall = p_tall
	for i in 8:
		var out := Vector2.from_angle(TAU * (i + 0.5) / 8) * Vector2(1.0, 0.72)
		n._add(SaBrushBatch.arc(out * (FAR - 45.0 * (i % 2)), out * half * 0.3, 0.24), 0.0, half * 1.9, BOOM)
	return n


static func _make(ctx: SkillContext, at: Vector2) -> SaInkThrowFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaInkThrowFx.new()
	ctx.add_to_world(n, at)
	n.z_index = 6
	n._low = Node2D.new()
	n._flow = Node2D.new()
	for c: Node2D in [n._flow, n._low]:
		n.add_child(c)
		SaBrushBatch.under(c)
		c.material = SaBrushBatch.dry_look()
	n._low.draw.connect(n._draw_low)
	n._flow.draw.connect(n._draw_flow)
	return n


func _add(way: PackedVector2Array, start: float, size: float, took: float) -> void:
	ways.append(way)
	starts.append(start)
	sizes.append(size)
	_end = maxf(_end, start + took)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(foe) and _t <= LOCK:  # 자리가 정해질 때까지만 적을 따라간다
		global_position = InkForms.leash(home, foe.global_position)
	if _t >= _end + _hold + DRY:
		queue_free()
		return
	for c: CanvasItem in [_low, _flow]:
		c.queue_redraw()


## 빨려 든 몫 (0~1): 처음엔 천천히, 끝에 확.
func _suck() -> float:
	var u := clampf((_t - _end + SUCK) / SUCK, 0.0, 1.0)
	return u * u


func _fade() -> float:
	return clampf((_end + _hold + DRY - _t) / DRY, 0.0, 1.0)


## 흩뿌린 획 i의 마른 몫 (0~1): 이어받을 획이 있으면 그것이 나간 뒤에, 없으면 닿고 HOLD 뒤에.
func _spent(i: int) -> float:
	var next := i + InkForms.ARMS
	return clampf((_t - (starts[next] + FLY * 0.5 if next < ways.size() else _end + _hold)) / THROWN, 0.0, 1.0)


## 획 끝에서 튄 먹: 닿는 순간 가던 쪽으로 길쭉하게.
func _paint_tips(b: SaBrushBatch) -> void:
	for i in ways.size():
		var age := _t - starts[i] - FLY
		if age <= -0.02:
			continue
		var go := (ways[i][-1] - ways[i][-2]).normalized()
		var open := StrokeReveal.ease_out(clampf((age + 0.02) / SPLASH, 0.0, 1.0))
		b.piece(ways[i][-1] - go * sizes[i] * TIP_BACK * open, Vector2(1.5, 0.86) * sizes[i] * lerpf(0.5, 1.0, open), go.angle(), Color(SaBrushBatch.INK, 1.0 - clampf(_spent(i) * 1.5, 0.0, 1.0)))  # 획보다 먼저: 튄 먹만 따로 남지 않는다


## 바닥 얼룩: 터지는 먹은 발밑 하나, 흩뿌린 먹은 획 끝마다 튄 먹.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	if not focus:
		_paint_tips(b)
		b.flush(_low, SaBrushBatch.SPLAT)
		return
	var k := clampf(_t / (_end - SUCK), 0.0, 1.0)
	var in_k := _suck()
	var pop := clampf((_t - _end) / 0.12, 0.0, 1.0)
	for layer in 3:  # 먹 둘 (돌려 겹쳐 속을 채움) + 보라 물기
		var c := Color(SaBrushBatch.VIOLET if layer == 2 else SaBrushBatch.INK, _fade() * (0.6 if layer == 2 else 1.0))
		b.piece(Vector2.ZERO, Vector2(1.0, 0.62) * sizes[0] * (0.5 + 1.0 * k - 0.35 * in_k + 2.1 * sqrt(pop)) * (0.84 if layer == 2 else 1.0), 0.9 * layer, c)
	b.flush(_low, SaBrushBatch.SPLAT)


## 획: 모여드는 먹 줄기 → 솟구치는 붓 획 꽃 (터지는 먹), 사방으로 뻗는 획 (흩뿌린 먹).
func _draw_flow() -> void:
	var b := SaBrushBatch.new()
	if not focus:
		for i in ways.size():
			var k := sqrt(clampf((_t - starts[i]) / FLY, 0.0, 1.0))
			var off := _spent(i)
			if k <= 0.0 or off >= 1.0:
				continue
			_stroke(b, ways[i], sizes[i], i, off, k, i >= InkForms.ARMS)
		b.flush(_flow, SaBrushBatch.LINE)
		return
	if _t < _end:  # 뻗어 와서 그대로 보이다가, 꼬리부터 한꺼번에 빨려 들어 발밑에 짙게 뭉친다
		var k := clampf(_t / (_end - SUCK), 0.0, 1.0)
		for i in ways.size():
			_stroke(b, ways[i], GATHER * WIDTHS[i % WIDTHS.size()], i, _suck() * 0.8, k * (2.0 - k), true)  # 바깥 끝은 붓털마다 다른 데서 스며 나온다 (네모 끝이 아니게)
	var up := clampf((_t - _end) / 0.09, 0.0, 1.0)
	if up > 0.0:
		var off := clampf((_t - _end - _hold) / PASS, 0.0, 1.0)
		var order: Array = [0, 6, 1, 5, 2, 4, 3] if off < 1.0 else []  # 바깥 꽃잎부터: 가운데가 맨 위 (보라 속이 한쪽으로 덮이지 않게)
		for i: int in order:  # 한지빛은 모두 맨 밑에: 꽃 전체의 둘레에만 보인다
			_rim(b, _petal(i), PETAL * WIDTHS[i], i, off, sqrt(up))
		for i: int in order:
			_stroke(b, _petal(i), PETAL * WIDTHS[i], i, off, sqrt(up), false, PETAL_CORE)
	b.flush(_flow, SaBrushBatch.LINE)


func _petal(i: int) -> PackedVector2Array:
	var side := (i - 3) / 3.0
	var root := Vector2(side * 26.0, 6.0)
	return SaBrushBatch.arc(root, root + Vector2(side * tall * 0.95, -tall * (1.0 - 0.38 * absf(side)) * LONG[i]), -0.2 * side + BENDS[i] * 0.5)


## _stroke의 몸과 붓털 자리에 EDGE만큼 넓은 한지빛 밑획.
func _rim(b: SaBrushBatch, way: PackedVector2Array, wide: float, i: int, off: float, to: float) -> void:
	var turn := 1.0 if i % 2 == 0 else -1.0
	b.soak = 0.0
	b.gone = pow(off, LAG[0])
	b.ribbon(way, wide + EDGE, PAPER, 0.0, to * 0.91)
	for n in HAIRS.size():
		var h: Array = HAIRS[n]
		b.gone = pow(off, LAG[2 + n])
		b.ribbon(SaBrushBatch.beside(way, wide * float(h[0]) * turn, 0.5, 1.0), wide * float(h[1]) + EDGE, PAPER, 0.0, minf(to * (float(h[2]) + 0.01), 1.0))


## 붓 획 하나: 먹빛 몸과 저마다 다른 데서 끝나는 붓털 셋, 속은 보라, 그 위에 마른 결 하나. off = 안쪽부터 마른 몫, next = 떠난 쪽이 스며 나오는 획.
func _stroke(b: SaBrushBatch, way: PackedVector2Array, wide: float, i: int, off: float, to: float, next: bool = false, core: float = CORE) -> void:
	var turn := 1.0 if i % 2 == 0 else -1.0
	b.gone = pow(off, LAG[0])
	b.soak = ROOT[0] if next else 0.0
	b.ribbon(way, wide, SaInkPathFx.WET, 0.0, to * 0.9)
	for n in HAIRS.size():
		var h: Array = HAIRS[n]
		b.gone = pow(off, LAG[2 + n])
		b.soak = ROOT[2 + n] if next else 0.0
		b.ribbon(SaBrushBatch.beside(way, wide * float(h[0]) * turn, 0.5, 1.0), wide * float(h[1]), SaInkPathFx.WET, 0.0, to * float(h[2]))
	b.gone = pow(off, LAG[1])
	b.soak = ROOT[1] if next else 0.0
	b.ribbon(way, wide * core, HEART, 0.04, to * 0.86)
	b.gone = off
	b.ribbon(SaBrushBatch.beside(way, wide * -0.1 * turn), wide * 0.1, SaInkPathFx.WET, 0.1, to * 0.7)
	b.ribbon(SaBrushBatch.beside(way, wide * 0.1 * turn), wide * 0.08, SaBrushBatch.VIOLET, 0.12, to * 0.8)
