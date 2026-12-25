class_name SaInkThrowFx
extends Node2D
## 발묵 변형 그림 (32).
## 흩뿌린 먹(spatter): 길 끝에서 먹 방울들이 높이 던져져 사방에 떨어져 번지고, 떨어진 자리에서 더 작은 방울이 또 튄다.
## 터지는 먹(burst): 번진 먹이 가장 센 적의 발밑으로 줄기줄기 모여들고, 다 모이면 그 뒤에서 먹 획들이 꽃처럼 솟구친다.
## 바닥 먹은 몸 아래 층 (얼룩 한 번 · 획 한 번), 나는 방울만 위층 한 번. 그림만 — on_land가 때를 알린다.

const FLY := 0.32
const PULL := 0.34
const HOLD := 0.55
const DRY := 0.45

var on_land: Callable
var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var focus := false
var foe: Node2D
var tall := 210.0
var _t := 0.0
var _end := 0.0
var _landed := 0
var _low: Node2D
var _flow: Node2D
var _turns := PackedFloat32Array()


## drops = [[떠나는 자리, 떨어지는 자리, 떠나는 때, 얼룩 반지름], …] (세계 좌표).
static func spatter(ctx: SkillContext, at: Vector2, drops: Array) -> SaInkThrowFx:
	var n := _make(ctx, at)
	if n == null:
		return null
	for d: Array in drops:
		n._add(PackedVector2Array([(d[0] as Vector2) - at, (d[1] as Vector2) - at]), d[2], d[3], FLY)
	return n


## path = 먹이 번져 있던 자리들 (세계 좌표), half = 적 몸 반지름.
static func burst(ctx: SkillContext, p_foe: Node2D, path: PackedVector2Array, half: float, p_tall: float) -> SaInkThrowFx:
	var at := p_foe.global_position
	var n := _make(ctx, at)
	if n == null:
		return null
	n.focus = true
	n.foe = p_foe
	n.tall = p_tall
	for i in path.size():
		n._add(SaBrushBatch.arc(path[i] - at, (path[i] - at).normalized() * half * 0.6, 0.22 if i % 2 == 0 else -0.22), 0.03 * (i % 3), half * 1.9, PULL)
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
	if focus:
		if _landed == 0 and _t >= _end:
			_landed = 1
			if on_land.is_valid():
				on_land.call(0)
	else:
		while _landed < ways.size() and _t >= starts[_landed] + FLY:
			if on_land.is_valid():
				on_land.call(_landed)
			_landed += 1
	if _t >= _end + HOLD + DRY:
		queue_free()
		return
	for c: CanvasItem in [self, _low, _flow]:
		c.queue_redraw()


func _fade() -> float:
	return clampf((_end + HOLD + DRY - _t) / DRY, 0.0, 1.0)


## 바닥 얼룩: 떨어진 자리마다 (흩뿌린 먹) / 발밑 하나 (터지는 먹).
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	var a := _fade()
	for layer in 3:  # 먹 둘 (돌려 겹쳐 속을 채움) + 보라
		var c := Color(SaBrushBatch.VIOLET if layer == 2 else SaBrushBatch.INK, a * (0.6 if layer == 2 else 1.0))  # 먹이 몸통, 보라는 물기
		if focus:
			var k := clampf(_t / maxf(_end, 0.01), 0.0, 1.0)
			var pop := clampf((_t - _end) / 0.12, 0.0, 1.0)
			b.piece(Vector2.ZERO, Vector2(1.0, 0.62) * sizes[0] * (0.5 + 1.1 * k + 1.9 * sqrt(pop)) * (0.84 if layer == 2 else 1.0), _turns[0] * 0.0 + 0.9 * layer, c)
			continue
		for i in ways.size():
			var s := _t - starts[i] - FLY
			if s >= 0.0:
				var big := sizes[i] * 1.7 * lerpf(0.4, 1.0, sqrt(clampf(s / 0.12, 0.0, 1.0)))
				b.piece(ways[i][1], Vector2(1.0, 0.7 + 0.25 * (i % 3) * 0.5) * big * (0.84 if layer == 2 else 1.0), _turns[i] + 1.1 * layer, c)
	b.flush(_low, SaBrushBatch.SPLAT)


## 획: 모여드는 먹 줄기 → 솟구치는 붓 획 꽃 (터지는 먹만).
func _draw_flow() -> void:
	var b := SaBrushBatch.new()
	if not focus:  # 먹 가지: 방울이 지나간 바닥에 붓 획이 남아 자리에서 자리로 뻗는다 (둥근 얼룩뿐인 완성과 갈린다)
		for layer in 2:
			for i in ways.size():
				var k := clampf((_t - starts[i]) / FLY, 0.0, 1.0)
				if k > 0.0:
					var way := SaBrushBatch.arc(ways[i][0], ways[i][1], 0.3 if i % 2 == 0 else -0.24)
					b.ribbon(way, sizes[i] * (1.5 if layer == 0 else 0.8), Color(SaBrushBatch.INK if layer == 0 else SaBrushBatch.VIOLET, _fade() * (1.0 if layer == 0 else 0.6)), (1.0 - _fade()) * 0.6, k)
		b.flush(_flow, SaBrushBatch.STROKE)
		return
	if _t < _end + 0.2:
		for layer in 2:
			for i in ways.size():
				var k := clampf((_t - starts[i]) / PULL, 0.0, 1.0)
				if k > 0.0:
					b.ribbon(ways[i], 88.0 if layer == 0 else 46.0, SaBrushBatch.INK if layer == 0 else SaBrushBatch.VIOLET,
						clampf((_t - starts[i] - PULL * 0.35) / (PULL * 0.8), 0.0, 1.0), k * (2.0 - k))
	var up := clampf((_t - _end) / 0.16, 0.0, 1.0)
	if up > 0.0:
		var dry := 1.0 - _fade()
		for layer in 3:
			for i in 7:
				var side := (i - 3) / 3.0
				var h := tall * (1.0 - 0.38 * absf(side)) * (1.0 - 0.12 * layer)
				var root := Vector2(side * 26.0, 6.0)
				var way := SaBrushBatch.arc(root, root + Vector2(side * tall * 0.72, -h), -0.2 * side)
				var c: Color = [SaBrushBatch.INK, SaBrushBatch.VIOLET, SaBrushBatch.LIGHT][layer]
				b.ribbon(way, [96.0, 66.0, 24.0][layer], Color(c, _fade() * (0.9 if layer < 2 else 0.8)), dry * 0.7, sqrt(up))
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
		tails.ribbon(way, sizes[i] * 0.34, SaBrushBatch.INK, maxf(k - 0.3, 0.0), k, true)
		var at := SaBrushBatch.along(way, k)
		var go := (SaBrushBatch.along(way, k + 0.04) - SaBrushBatch.along(way, k - 0.04)).angle()
		beads.piece(at, Vector2(0.95, 0.5) * sizes[i], go, SaBrushBatch.INK)  # 나는 쪽으로 길쭉한 튄 먹 (둥근 공이 아니게)
	tails.flush(self, SaBrushBatch.LINE)
	beads.flush(self, SaBrushBatch.SPLAT)
