class_name SaThreadFx
extends Node2D
## 풀벌레 변형 '번지는 나비' 그림 (32): 큰 나비 셋이 적에서 적으로 건너가고, 지나간 자리마다 보랏빛 먹 획이 그어져 떼가 줄에 꿰인다.
## 줄은 나비마다 끊기지 않는 붓 한 획이다 (33): 꿴 적에서 눌려 굵어지고, 무는 순간 그 자리에 짧은 획이 가로질러 튄다 (갈수록 크게).
## 다 건너면 줄이 팽팽하게 당겨졌다가 앞(떠난 곳)에서부터 WIPE초에 걸쳐 걷힌다. 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 피해는 CritterForms가 같은 때에.

const LEG := 0.15   ## 한 적에서 다음 적까지 (초)
const WIPE := 0.3
const DRY := 0.22   ## 나비가 날아올라 사라지는 데
const STEPS := 8    ## 한 다리의 점 수
const WIDE := 46.0
const TAUT := 0.09  ## 다 건넌 뒤 줄이 곧게 당겨지는 초
const STITCH := 0.2 ## 무는 획이 보이는 초
const PRESS := 0.55 ## 꿴 적에서 더 굵어지는 몫
const EDGE := Color(0.24, 0.12, 0.34)
const BODY := Color(0.86, 0.5, 1.0)

var knots: Array[PackedVector2Array] = []    ## 나비마다: 꿴 자리들 (줄이 당겨질 때의 곧은 길)
var threads: Array[PackedVector2Array] = []  ## 나비마다: 떠난 곳, 지나는 적들
var size := 150.0
var _t := 0.0
var _low: Node2D


## stops = 나비마다 들르는 자리들 (세계 좌표, 첫 자리 = 떠난 곳).
static func cast(ctx: SkillContext, at: Vector2, stops: Array[PackedVector2Array], p_size: float) -> SaThreadFx:
	if ctx == null or not is_instance_valid(ctx.fx) or stops.is_empty():
		return null
	var n := SaThreadFx.new()
	for s in stops:
		n.threads.append(_curve(s, at))
		n.knots.append(s)
		for i in s.size():
			n.knots[-1][i] = s[i] - at
	n.size = p_size
	ctx.add_to_world(n, at)
	n.z_index = 6
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._draw_low)
	return n


## 자리들을 부드럽게 잇는 길 (자리마다 STEPS점).
static func _curve(s: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in s.size() - 1:
		var a := s[maxi(i - 1, 0)] - at
		var d := s[mini(i + 2, s.size() - 1)] - at
		for k in STEPS:
			out.append((s[i] - at).cubic_interpolate(s[i + 1] - at, a, d, float(k) / STEPS))
	out.append(s[s.size() - 1] - at)
	return out


static func legs(way: PackedVector2Array) -> int:
	return (way.size() - 1) / STEPS


func _process(delta: float) -> void:
	_t += delta
	var end := 0.0
	for w in threads:
		end = maxf(end, legs(w) * LEG)
	if _t >= end + maxf(TAUT + WIPE, STITCH):
		queue_free()
		return
	queue_redraw()
	_low.queue_redraw()


func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for layer in 2:
		for i in threads.size():
			var n := legs(threads[i])
			var over := _t - n * LEG
			var gone := clampf((over - TAUT) / WIPE, 0.0, 1.0)
			var c := EDGE if layer == 0 else BODY
			c.a = 1.0 - gone * gone
			_thread(b, _pulled(i, clampf(over / TAUT, 0.0, 1.0)), WIDE * (1.0 if layer == 0 else 0.6) * (1.0 - 0.35 * gone), c, gone * 0.9, clampf(_t / (n * LEG), 0.0, 1.0))
	b.flush(_low, SaBrushBatch.LINE)


## 줄 i의 길: tight = 0 휜 길 → 1 적에서 적으로 곧게 당겨진 길.
func _pulled(i: int, tight: float) -> PackedVector2Array:
	var out := threads[i].duplicate()
	if tight > 0.0:
		for k in out.size():
			out[k] = out[k].lerp(SaBrushBatch.along(knots[i], float(k) / (out.size() - 1)), tight)
	return out


## 끊기지 않는 붓 한 획 (from~to = 보이는 몫, 뾰족한 끝이 나비 쪽): 자리(knot)마다 눌려 굵고 그 사이는 가늘다.
func _thread(b: SaBrushBatch, way: PackedVector2Array, wide: float, c: Color, from: float, to: float) -> void:
	if to - from < 0.01:
		return
	var n := way.size() - 1
	var base := b.pts.size()
	for i in n + 1:
		var u := lerpf(from, to, float(i) / n)
		var side := (SaBrushBatch.along(way, u + 0.02) - SaBrushBatch.along(way, u - 0.02)).orthogonal().normalized()
		var press := 0.5 + 0.5 * cos(u * n / STEPS * TAU)
		side *= wide * 0.5 * (1.0 - PRESS * 0.5 + PRESS * press)
		b.pts.append_array([SaBrushBatch.along(way, u) + side, SaBrushBatch.along(way, u) - side])
		b.uvs.append_array([Vector2(float(i) / n, 0.0), Vector2(float(i) / n, 1.0)])
		b.cols.append_array([c, c])
		if i > 0:
			var j := base + i * 2
			b.idx.append_array([j - 2, j - 1, j, j - 1, j + 1, j])


## 무는 순간: 줄을 가로질러 튀는 짧은 획 하나 (먹 바탕에 맑은 보라 심). 뒤로 갈수록 크고, 마지막 적이 가장 크다.
func _stitches() -> void:
	var b := SaBrushBatch.new()
	for i in threads.size():
		var w := threads[i]
		var n := legs(w)
		for k in range(1, n + 1):
			var age := (_t - k * LEG) / STITCH
			if age < 0.0 or age >= 1.0:
				continue
			var go := (w[k * STEPS] - w[k * STEPS - 2]).normalized().rotated(1.1 if (i + k) % 2 == 0 else -1.1)
			var long := size * (0.36 + 0.3 * k / n)
			var at := w[k * STEPS] + Vector2(0, -24.0)
			var line := SaBrushBatch.arc(at - go * long * 0.5, at + go * long * 0.5, 0.16, 8)
			var from := clampf(age * 1.5 - 0.6, 0.0, 0.85)
			var to := minf(0.35 + age * 5.0, 1.0)
			b.ribbon(line, long * 0.3, Color(SaBrushBatch.INK, 1.0 - age * age), from, to)
			b.ribbon(line, long * 0.13, Color(SaBrushBatch.LIGHT, 1.0 - age * age), from, to)
	b.flush(self, SaBrushBatch.LINE)


func _draw() -> void:
	_stitches()
	var b := SaBrushBatch.new()
	for i in threads.size():
		var w := threads[i]
		var n := legs(w)
		var u := clampf(_t / (n * LEG), 0.0, 1.0)
		var over := clampf((_t - n * LEG) / DRY, 0.0, 1.0)
		var go := (SaBrushBatch.along(w, minf(u + 0.03, 1.0)) - SaBrushBatch.along(w, maxf(u - 0.03, 0.0))).normalized()
		var at := SaBrushBatch.along(w, u) + go * 70.0 * over + Vector2(0, -26.0 - 30.0 * over)
		var flap := 0.45 + 0.55 * absf(sin(_t * 24.0 + i * 1.7))
		b.piece(at, Vector2(flap, 1.0) * size, go.angle() + PI * 0.5, Color(1, 1, 1, 1.0 - over))
	b.flush(self, SaBrushBatch.WING)
