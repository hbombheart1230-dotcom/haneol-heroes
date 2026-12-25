class_name SaThreadFx
extends Node2D
## 풀벌레 변형 '번지는 나비' 그림 (32): 큰 나비 셋이 적에서 적으로 건너가고, 지나간 자리마다 보랏빛 먹 획이 그어져 떼가 줄에 꿰인다.
## 다 건너면 줄은 WIPE초에 걸쳐 앞(떠난 곳)에서부터 걷힌다. 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 피해는 CritterForms가 같은 때에.

const LEG := 0.15   ## 한 적에서 다음 적까지 (초)
const WIPE := 0.3
const DRY := 0.22   ## 나비가 날아올라 사라지는 데
const STEPS := 8    ## 한 다리의 점 수
const WIDE := 64.0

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
	if _t >= end + maxf(WIPE, DRY):
		queue_free()
		return
	queue_redraw()
	_low.queue_redraw()


## 다리마다 획 하나씩: 나비가 지나는 만큼 그어지고, 다 건넌 뒤 앞에서부터 걷힌다.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for layer in 2:
		for w in threads:
			var n := legs(w)
			var head := _t / LEG
			var tail := clampf((_t - n * LEG) / WIPE, 0.0, 1.0) * n
			for i in n:
				var from := clampf(tail - i, 0.0, 1.0)
				var to := clampf(head - i, 0.0, 1.0)
				if to > from:
					b.ribbon(w.slice(i * STEPS, (i + 1) * STEPS + 1), WIDE * (1.0 if layer == 0 else 0.62), SaBrushBatch.INK if layer == 0 else SaBrushBatch.VIOLET, from, to)
	b.flush(_low, SaBrushBatch.STROKE)


func _draw() -> void:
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
