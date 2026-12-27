class_name SaThreadFx
extends Node2D
## 풀벌레 변형 '번지는 나비' 그림 (32): 큰 나비 셋이 적에서 적으로 건너가고, 지나간 자리마다 보랏빛 먹 획이 그어져 떼가 줄에 꿰인다.
## 줄은 나비마다 끊기지 않는 붓 한 획이다 (33): 꿴 적에서 눌려 굵어지고, 무는 순간 그 자리에 짧은 획이 가로질러 튄다 (갈수록 크게).
## 다 건너면 줄이 팽팽하게 당겨졌다가 앞(떠난 곳)에서부터 WIPE초에 걸쳐 걷힌다. 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 피해는 CritterForms가 같은 때에.

const LEG := 0.15   ## 한 적에서 다음 적까지 (초)
const WIPE := 0.3
const DRY := 0.22   ## 나비가 날아올라 사라지는 데
const STEPS := 8    ## 한 다리의 점 수
const WIDE := 44.0
const BUD := 0.5    ## 한 적에게서 셋이 함께 떠날 때의 크기 몫: 첫 다리를 건너며 다 자란다 (떠난 자리에서 한 덩이로 뭉치지 않게)
const TAUT := 0.09  ## 다 건넌 뒤 줄이 곧게 당겨지는 초
const STITCH := 0.26 ## 무는 획이 보이는 초
const PRESS := 0.55 ## 꿴 적에서 더 굵어지는 몫
const HAIRS: Array[Vector4] = [Vector4(-0.52, 0.12, 0.12, 0.1), Vector4(-0.36, 0.2, 0.03, 0.0), Vector4(0.38, 0.22, 0.0, 0.07),
	Vector4(-0.24, 0.13, 0.08, 0.3), Vector4(0.0, 0.24, 0.02, 0.12), Vector4(0.17, 0.07, 0.18, 0.42)]  ## 붓털 [옆 자리, 굵기 (둘 다 획 폭의 몫), 늦게 시작, 먼저 끝나는 몫]
const DARK := 3         ## 앞의 이만큼은 먹 (획 밖으로 비져나가 끝이 갈라진다), 마지막 하나는 밝은 결, 나머지는 보라
const SPLIT := 0.3      ## 먹 바탕은 획 끝의 이 몫 앞에서 멈춘다: 거기부터는 붓털만

var knots: Array[PackedVector2Array] = []    ## 나비마다: 꿴 자리들 (줄이 당겨질 때의 곧은 길)
var threads: Array[PackedVector2Array] = []  ## 나비마다: 떠난 곳, 지나는 적들
var bites: Array[Dictionary] = []            ## 무는 획마다 {i 나비, k 몇째 자리, foe 적, at 자리, live 물 적이 서 있나, done 물었나}
var size := 150.0
var _t := 0.0
var _low: Node2D


## stops = 나비마다 들르는 자리들 (세계 좌표, 첫 자리 = 떠난 곳). prey = stops와 나란히 그 자리에서 물 적 (없으면 null: 획 없음).
static func cast(ctx: SkillContext, at: Vector2, stops: Array[PackedVector2Array], p_size: float, prey: Array[Array]) -> SaThreadFx:
	if ctx == null or not is_instance_valid(ctx.fx) or stops.is_empty():
		return null
	var n := SaThreadFx.new()
	for s in stops:
		n.threads.append(_curve(s, at))
		n.knots.append(s)
		for i in s.size():
			n.knots[-1][i] = s[i] - at
	for i in prey.size():
		for k in prey[i].size():
			if is_instance_valid(prey[i][k]):
				n.bites.append({"i": i, "k": k, "foe": weakref(prey[i][k]), "at": stops[i][k] - at, "live": true, "done": false})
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
	_follow()
	queue_redraw()
	_low.queue_redraw()


## 무는 획은 닿는 순간 적이 선 자리에. 닿기 전에 쓰러지거나 숨은 적의 획은 거둔다 (빈자리에 튀지 않게).
## 살았는지는 닿기 바로 앞 틀까지만 본다: 이 한 입에 쓰러진 적에게는 획이 남는다.
func _follow() -> void:
	for m in bites:
		if m["done"]:
			continue
		m["done"] = _t >= int(m["k"]) * LEG
		var e := (m["foe"] as WeakRef).get_ref() as Enemy
		if not m["done"]:
			m["live"] = e != null and CritterForms.open(e)
		if e and m["live"]:
			m["at"] = e.global_position - global_position


func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for i in threads.size():
		var n := legs(threads[i])
		var over := _t - n * LEG
		var gone := clampf((over - TAUT) / WIPE, 0.0, 1.0)
		var knob := 0.0 if _loops(i) else PRESS
		var press := func(u: float) -> float: return (1.0 - PRESS + knob * (0.5 + 0.5 * cos(u * n * TAU))) * minf(0.35 + u * n, 1.0)
		hairs(b, _pulled(i, clampf(over / TAUT, 0.0, 1.0)), WIDE * (1.0 - 0.35 * gone), press, gone * 0.9, clampf(_t / (n * LEG), 0.0, 1.0), 1.0 - gone * gone)
	b.flush(_low, SaBrushBatch.LINE)


## 줄 i의 길: tight = 0 휜 길 → 1 적에서 적으로 조금 곧게 당겨진 길.
func _pulled(i: int, tight: float) -> PackedVector2Array:
	var out := threads[i].duplicate()
	if tight > 0.0:
		for k in out.size():
			out[k] = out[k].lerp(SaBrushBatch.along(knots[i], float(k) / (out.size() - 1)), tight * 0.25)
	return out


## 붓 한 획 (길의 from~to): 먹 바탕 위에 붓털 몇 올이 저마다 다르게 시작하고 끊겨, 매끈한 띠가 아니라 갈라진 붓결로 보인다.
## press(u) = 길의 u(0~1)에서 누른 굵기 몫. LINE으로 flush.
static func hairs(b: SaBrushBatch, way: PackedVector2Array, wide: float, press: Callable, from: float, to: float, a: float) -> void:
	if to - from < 0.01 or a <= 0.01:
		return
	var mid := PackedVector2Array()   # 자리와 (옆 방향 × 굵기)를 한 번만 셈하고, 가닥은 모두 이 표에서 읽는다
	var side := PackedVector2Array()
	var n := way.size() - 1
	for i in n + 1:
		var u := lerpf(from, to, float(i) / n)
		var k: float = press.call(u)
		mid.append(SaBrushBatch.along(way, u))
		side.append((SaBrushBatch.along(way, u + 0.02) - SaBrushBatch.along(way, u - 0.02)).orthogonal().normalized() * wide * k)
	_strand(b, mid, side, 0.0, 0.78, 0.0, 1.0 - SPLIT, n, Color(SaBrushBatch.INK, a))
	for i in HAIRS.size():
		var h := HAIRS[i]
		var c := SaBrushBatch.INK if i < DARK else SaBrushBatch.LIGHT if i == HAIRS.size() - 1 else SaBrushBatch.VIOLET
		_strand(b, mid, side, h.x, h.y, h.z, 1.0 - h.w, n, Color(c, a))


## 가닥 하나: 획의 from~to 몫, 옆으로 off, 굵기 wide (둘 다 획 폭의 몫), 마디 n.
static func _strand(b: SaBrushBatch, mid: PackedVector2Array, side: PackedVector2Array, off: float, wide: float, from: float, to: float, n: int, c: Color) -> void:
	var base := b.pts.size()
	var last := mid.size() - 1
	for i in n + 1:
		var x := float(i) / n
		var f := lerpf(from, to, x) * last
		var j := mini(int(f), last - 1)
		var at := mid[j].lerp(mid[j + 1], f - j)
		var out := side[j].lerp(side[j + 1], f - j)
		b.pts.append(at + out * (off + wide * 0.5))
		b.pts.append(at + out * (off - wide * 0.5))
		b.uvs.append(Vector2(x, 0.0))
		b.uvs.append(Vector2(x, 1.0))
		b.cols.append(c)
		b.cols.append(c)
		if i > 0:
			var q := base + i * 2
			for v: int in [q - 2, q - 1, q, q - 1, q + 1, q]:
				b.idx.append(v)


## 홀로 선 적을 한 바퀴 돌아와 무는 줄인가 (가운데 자리에서는 눌리지 않는다).
func _loops(i: int) -> bool:
	return knots[i][0].is_equal_approx(knots[i][-1])


## 무는 순간: 줄을 가로질러 튀는 짧은 획 하나. 뒤로 갈수록 크고, 마지막 적이 가장 크다.
func _stitches() -> void:
	var b := SaBrushBatch.new()
	for m in bites:
		var i: int = m["i"]
		var k: int = m["k"]
		var w := threads[i]
		var n := legs(w)
		var age := (_t - k * LEG) / STITCH
		if not m["done"] or not m["live"] or age >= 1.0:
			continue
		var go := (w[k * STEPS] - w[k * STEPS - 2]).normalized().rotated(1.1 if (i + k) % 2 == 0 else -1.1)
		var long := size * (0.5 + 0.5 * k / n)
		var at := (m["at"] as Vector2) + Vector2(0, -24.0)
		var line := SaBrushBatch.arc(at - go * long * 0.5, at + go * long * 0.5, 0.16, 8)
		var from := clampf(age * 1.5 - 0.6, 0.0, 0.85)
		var to := minf(0.35 + age * 5.0, 1.0)
		hairs(b, line, long * 0.24, func(u: float) -> float: return smoothstep(0.0, 0.12, u + 0.07) * (1.0 - 0.6 * u), from, to, 1.0 - age * age)
	b.flush(self, SaBrushBatch.LINE)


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
		b.piece(at, Vector2(flap, 1.0) * size * lerpf(BUD, 1.0, smoothstep(0.0, 1.2, u * n)), go.angle() + PI * 0.5, Color(1, 1, 1, 1.0 - over))
	b.flush(self, SaBrushBatch.WING)
	_stitches()  # 나비 위로: 무는 획이 날개에 가리지 않게
