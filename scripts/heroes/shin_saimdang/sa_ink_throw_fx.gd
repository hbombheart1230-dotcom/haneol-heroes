class_name SaInkThrowFx
extends Node2D
## 발묵 변형 그림 (32).
## 흩뿌린 먹(spatter): 길 끝에서 먹 획들이 사방으로 고르게 뻗어 끝에서 튀고, 떨어진 자리에서 또 바깥으로 뻗는다 (둥근 얼룩은 없다).
## 터지는 먹(burst): 먹 줄기들이 가장 센 적의 둘레 사방에서 뻗어 오고, 터지기 SUCK초 전부터 눈에 보이게 발밑으로 빨려 든 뒤 한 번에 꽃처럼 솟구친다.
## 바닥 먹은 몸 아래 층 (얼룩 한 번 · 획 한 번), 나는 방울만 위층 한 번. 그림만 — 피해는 InkForms가 같은 때에.

const FLY := 0.32
const BOOM := 0.4   ## 솟구쳐 터지는 때
const SUCK := 0.12  ## 빨려 드는 동안 (터지기 바로 전)
const FAR := 235.0  ## 먹 줄기가 떠나는 거리
const LOCK := 0.24  ## 터질 자리가 정해지는 때 (터지기 0.16초 전). 그 뒤로 적이 떠나면 빗나간다
const ROOT := 1.8   ## 흩뿌린 획의 뿌리 굵기 배율
const HOLD := 0.55
const DRY := 0.45

var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var focus := false
var foe: Node2D
var home := Vector2.ZERO
var tall := 210.0
var _t := 0.0
var _end := 0.0
var _low: Node2D
var _flow: Node2D
var _turns := PackedFloat32Array()


## drops = InkForms.drops_of (세계 좌표).
static func spatter(ctx: SkillContext, at: Vector2, drops: Array) -> SaInkThrowFx:
	var n := _make(ctx, at)
	if n == null:
		return null
	for d: Array in drops:
		n._add(PackedVector2Array([(d[0] as Vector2) - at, (d[1] as Vector2) - at]), d[2], d[3], FLY)
	return n


## half = 적 몸 반지름.
static func burst(ctx: SkillContext, p_foe: Node2D, half: float, p_tall: float, p_home: Vector2) -> SaInkThrowFx:
	var at := p_foe.global_position
	var n := _make(ctx, at)
	if n == null:
		return null
	n.focus = true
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
	n._low.draw.connect(n._draw_low)
	n._flow.draw.connect(n._draw_flow)
	return n


func _add(way: PackedVector2Array, start: float, size: float, took: float) -> void:
	ways.append(way)
	starts.append(start)
	sizes.append(size)
	_turns.append(VfxRng.f() * TAU)
	_end = maxf(_end, start + took)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(foe) and _t <= LOCK:  # 자리가 정해질 때까지만 적을 따라간다
		global_position = InkForms.leash(home, foe.global_position)
	if _t >= _end + HOLD + DRY:
		queue_free()
		return
	for c: CanvasItem in [self, _low, _flow]:
		c.queue_redraw()


## 빨려 든 몫 (0~1): 처음엔 천천히, 끝에 확.
func _suck() -> float:
	var u := clampf((_t - _end + SUCK) / SUCK, 0.0, 1.0)
	return u * u


func _fade() -> float:
	return clampf((_end + HOLD + DRY - _t) / DRY, 0.0, 1.0)


## 바닥 얼룩: 발밑 하나 (터지는 먹만).
func _draw_low() -> void:
	if not focus:
		return
	var b := SaBrushBatch.new()
	var k := clampf(_t / (_end - SUCK), 0.0, 1.0)
	var in_k := _suck()
	var pop := clampf((_t - _end) / 0.12, 0.0, 1.0)
	for layer in 3:  # 먹 둘 (돌려 겹쳐 속을 채움) + 보라 물기
		var c := Color(SaBrushBatch.VIOLET if layer == 2 else SaBrushBatch.INK, _fade() * (0.6 if layer == 2 else 1.0))
		b.piece(Vector2.ZERO, Vector2(1.0, 0.62) * sizes[0] * (0.5 + 1.0 * k - 0.35 * in_k + 2.1 * sqrt(pop)) * (0.84 if layer == 2 else 1.0), 0.9 * layer, c)
	b.flush(_low, SaBrushBatch.SPLAT)


## 획: 모여드는 먹 줄기 → 솟구치는 붓 획 꽃 (터지는 먹만).
func _draw_flow() -> void:
	var b := SaBrushBatch.new()
	if not focus:  # 뿌리에서 뻗어 끝에서 튀는 획 (그림을 뒤집음: 튀는 쪽이 바깥)
		for layer in 2:
			for i in ways.size():
				var k := clampf((_t - starts[i]) / FLY, 0.0, 1.0)
				if k > 0.0:
					var way := SaBrushBatch.arc(ways[i][0], ways[i][1], 0.1 if i % 2 == 0 else -0.1)
					b.ribbon(way, sizes[i] * (1.0 if layer == 0 else 0.5), Color(SaBrushBatch.INK if layer == 0 else SaBrushBatch.VIOLET, _fade() * (1.0 if layer == 0 else 0.7)), (1.0 - _fade()) * 0.6, sqrt(k), true, ROOT)
		b.flush(_flow, SaBrushBatch.STROKE)
		return
	if _t < _end:  # 뻗어 와서 그대로 보이다가, 꼬리부터 한꺼번에 빨려 들어 발밑에 짙게 뭉친다
		var k := clampf(_t / (_end - SUCK), 0.0, 1.0)
		for layer in 2:
			for i in ways.size():
				b.ribbon(ways[i], 104.0 if layer == 0 else 56.0, SaBrushBatch.INK if layer == 0 else SaBrushBatch.VIOLET, _suck() * 0.7, k * (2.0 - k))
	var up := clampf((_t - _end) / 0.09, 0.0, 1.0)
	if up > 0.0:
		var dry := 1.0 - _fade()
		for layer in 3:
			for i in 7:
				var side := (i - 3) / 3.0
				var h := tall * (1.0 - 0.38 * absf(side)) * (1.0 - 0.12 * layer)
				var root := Vector2(side * 26.0, 6.0)
				var way := SaBrushBatch.arc(root, root + Vector2(side * tall * 0.95, -h), -0.2 * side)
				var c: Color = [SaBrushBatch.INK, SaBrushBatch.VIOLET, SaBrushBatch.LIGHT][layer]
				b.ribbon(way, [112.0, 74.0, 26.0][layer], Color(c, _fade() * (0.9 if layer < 2 else 0.8)), dry * 0.7, sqrt(up))
	b.flush(_flow, SaBrushBatch.STROKE)


## 나는 방울: 높이 던져져 떨어진다 (흩뿌린 먹만). 앞은 튄 먹, 뒤로 가는 꼬리.
func _draw() -> void:
	if focus:
		return
	var tails := SaBrushBatch.new()
	var beads := SaBrushBatch.new()
	for i in ways.size():
		var k := (_t - starts[i]) / FLY
		if k <= 0.0 or k >= 1.0:
			continue
		var way := PackedVector2Array()
		for j in 9:
			var u := j / 8.0
			way.append(ways[i][0].lerp(ways[i][1], u) + Vector2(0, -ways[i][0].distance_to(ways[i][1]) * 1.7 * u * (1.0 - u)))
		tails.ribbon(way, sizes[i] * 0.2, SaBrushBatch.INK, maxf(k - 0.3, 0.0), k, true)
		var at := SaBrushBatch.along(way, k)
		var go := (SaBrushBatch.along(way, k + 0.04) - SaBrushBatch.along(way, k - 0.04)).angle()
		beads.piece(at, Vector2(0.55, 0.3) * sizes[i], go, SaBrushBatch.INK)  # 나는 쪽으로 길쭉한 튄 먹 (둥근 공이 아니게)
	tails.flush(self, SaBrushBatch.LINE)
	beads.flush(self, SaBrushBatch.SPLAT)
