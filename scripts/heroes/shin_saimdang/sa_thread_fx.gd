class_name SaThreadFx
extends Node2D
## 풀벌레 변형 '번지는 나비' 그림 (32): 큰 나비 셋이 적에서 적으로 건너가고, 지나간 자리마다 보랏빛 먹 획이 그어져 떼가 줄에 꿰인다.
## 다 건너면 줄은 WIPE초에 걸쳐 앞(떠난 곳)에서부터 걷힌다. 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 피해는 CritterForms가 같은 때에.

const LEG := 0.15   ## 한 적에서 다음 적까지 (초)
const WIPE := 0.3
const DRY := 0.22   ## 나비가 날아올라 사라지는 데
const STEPS := 8    ## 한 다리의 점 수
const LAP := 4      ## 획 꼬리가 다음 다리로 넘어가는 점 수
const LAG := 0.18   ## 걷힐 때 획과 획 사이의 늦음
const WIDE := 62.0
const BRUSH := preload("res://assets/vfx/enemy/element/iron_stroke.png")  ## 마른 붓 결과 짙고 옅음이 있는 회색 획 (색은 아래 것을 입힘)
const EDGE := Color(0.24, 0.12, 0.34)
const BODY := Color(0.86, 0.5, 1.0)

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


## 다리마다 마른 붓 획 하나 (들어갈 때 굵고 나갈 때 가늘게): 가는 꼬리가 다음 획의 굵은 머리 밑으로 이어져 줄 하나로 읽힌다.
## 보라가 몸, 먹은 가장자리. 다 건넌 뒤 앞에서부터 걷히며 갈라진 끝이 옅어진다.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for layer in 2:
		for w in threads:
			var n := legs(w)
			var gone := clampf((_t - n * LEG) / WIPE, 0.0, 1.0)
			for i in n:
				var way := w.slice(i * STEPS, mini((i + 1) * STEPS + LAP, w.size() - 1) + 1)
				var k := float(STEPS) / (way.size() - 1)
				var from := clampf(gone * (1.0 + LAG * (n - 1)) - LAG * i, 0.0, 1.0)  # 앞 획부터, 그러나 거의 함께 걷힌다 (끝 획이 홀로 안 남게)
				var to := clampf((_t / LEG - i) * k, 0.0, 1.0)
				var thick := 1.0 if i % 2 == 0 else 0.8  # 짙은 획과 옅은 획이 번갈아
				var c := Color(EDGE if layer == 0 else BODY, (1.0 - 0.8 * from) * (1.0 - smoothstep(0.15, 0.95, gone)) * (0.75 + 0.25 * thick))
				b.ribbon(way, WIDE * thick * (1.0 if layer == 0 else 0.7), c, from, to)
	b.flush(_low, BRUSH)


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
