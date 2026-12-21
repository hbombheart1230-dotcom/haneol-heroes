class_name AuraStrokes
extends RefCounted
## 거인 기운 붓 획 목록 (GiantAura·GiantAuraGround·GiantAuraEdge 공용, 순수 계산): 사임당식 삶 — 칠해짐 → 머묾 → 마름.
## STRIP: 지나온 자리를 기억해 휘는 띠로 (BrushStrip) — 머리(지금 자리)와 꼬리가 붓끝처럼 가늘게 빠진다 (12-20 astra: 곧은 획은 가시·파편으로 읽힘).
## WASH: 옅은 번짐이 퍼지며 커진다. 무작위는 VfxRng (시뮬 결정성). 그리기는 한 묶음 = 그리기 호출 1 (묶음마다 그림 한 장).

## 띠가 기억하는 마디 수.
const TRAIL := 9

## {p, v, age, life, on, dry, len, w, ink, core, cw, sd, trail, gap, tick, sway, hz, ph, wash} (+ 돌기: oc, r, th, spin, rise, sq, y).
var items: Array[Dictionary] = []
var _due: float = 0.0


## 이 벌을 그리는 그림 (띠 = 붓 한 획 그림, 번짐 = 먹 번짐).
static func tex_of(s: AuraStrokeSet) -> Texture2D:
	if s and s.painted and s.shape == AuraStrokeSet.Shape.STRIP:
		return s.painted
	return InkPaint.WASH if s and s.shape == AuraStrokeSet.Shape.WASH else InkPaint.STROKE


## level(0~1)만큼 set.rate로 이번 틱에 낼 획 수 (모자란 몫은 다음 틱으로).
func due(s: AuraStrokeSet, level: float, delta: float) -> int:
	if s == null or level <= 0.0:
		_due = 0.0
		return 0
	_due += s.rate * level * delta
	var n := int(_due)
	_due -= n
	return n


## 나아가는 획 하나 (dir = 나아갈 쪽, 비면 s.speed 쪽). unit = 몸 크기 단위.
func add(s: AuraStrokeSet, at: Vector2, unit: float, dir: Vector2 = Vector2.ZERO) -> void:
	if items.size() >= s.max_count:
		return
	var sp := s.speed.length() if dir != Vector2.ZERO else 1.0
	var d := (dir.normalized() * sp if dir != Vector2.ZERO else s.speed).rotated(VfxRng.range_f(-s.spread, s.spread))
	var it := _base(s, unit)
	it["p"] = at + Vector2(VfxRng.range_f(-1.0, 1.0), VfxRng.range_f(-1.0, 1.0)) * s.jitter * unit
	it["v"] = d * unit
	_start_trail(it)
	items.append(it)


## 가운데 oc를 도는 획 하나 (눈 소용돌이): 반지름 r에서 th부터 spin으로 돌며 rise로 오른다.
func add_orbit(s: AuraStrokeSet, oc: Vector2, r: float, th: float, spin: float, rise: float, squash: float, unit: float) -> void:
	if items.size() >= s.max_count:
		return
	var it := _base(s, unit)
	it.merge({"oc": oc, "r": r, "th": th, "spin": spin, "rise": rise * unit, "sq": squash, "y": 0.0})
	_orbit(it)
	_start_trail(it)
	items.append(it)


func _base(s: AuraStrokeSet, unit: float) -> Dictionary:
	var k := VfxRng.range_f(0.75, 1.25)
	return {"p": Vector2.ZERO, "v": Vector2.ZERO, "age": 0.0, "life": s.life * VfxRng.range_f(0.8, 1.2),
		"on": s.on_frac, "dry": s.dry_frac, "len": s.length * unit * k, "w": s.width * unit * k,
		"ink": s.ink, "core": s.core, "cw": s.core_width, "sd": VfxRng.range_i(0, 5),
		"sway": s.sway * unit, "hz": s.sway_hz, "ph": VfxRng.f() * TAU, "wash": s.shape == AuraStrokeSet.Shape.WASH,
		"dash": s.dashes, "dgap": s.dash_gap, "spark": s.spark, "sp": _spark_offsets(s, unit), "sps": s.spark_size * unit,
		"pt": s.painted != null and s.shape == AuraStrokeSet.Shape.STRIP}


## 불똥 점 자리 (획 끝에서의 어긋남, 태어날 때 한 번).
static func _spark_offsets(s: AuraStrokeSet, unit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in s.sparks:
		out.append(Vector2(VfxRng.range_f(-1.0, 1.0), VfxRng.range_f(-1.0, 0.4)) * s.spark_spread * unit)
	return out


## 띠 마디 간격 (초): 띠 길이를 빠르기로 나눈 것을 TRAIL마디로.
func _start_trail(it: Dictionary) -> void:
	var sp := maxf((it["v"] as Vector2).length(), 1.0)
	it["gap"] = float(it["len"]) / sp / float(TRAIL - 1)
	it["tick"] = 0.0
	it["trail"] = PackedVector2Array([it["p"]])


func _orbit(it: Dictionary) -> void:
	var th: float = it["th"]
	var r: float = it["r"]
	var sq: float = it["sq"]
	it["p"] = (it["oc"] as Vector2) + Vector2(cos(th) * r, sin(th) * r * sq - float(it["y"]))
	it["v"] = Vector2(-sin(th) * r, cos(th) * r * sq) * float(it["spin"]) - Vector2(0.0, it["rise"])


## 나이 들기·움직이기 (흔들림 포함)·띠 마디 남기기, 다 마른 획은 뺀다.
func step(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for it in items:
		it["age"] = float(it["age"]) + delta
		if float(it["age"]) >= float(it["life"]):
			continue
		if it.has("oc"):
			it["th"] = float(it["th"]) + float(it["spin"]) * delta
			it["y"] = float(it["y"]) + float(it["rise"]) * delta
			_orbit(it)
		else:
			var v: Vector2 = it["v"]
			var side := v.orthogonal().normalized() * float(it["sway"]) * sin(TAU * float(it["hz"]) * float(it["age"]) + float(it["ph"]))
			it["p"] = (it["p"] as Vector2) + (v + side) * delta
		it["tick"] = float(it["tick"]) + delta
		if float(it["tick"]) >= float(it["gap"]):
			it["tick"] = 0.0
			var tr: PackedVector2Array = it["trail"]
			tr.append(it["p"])
			if tr.size() > TRAIL:
				tr.remove_at(0)
			it["trail"] = tr
		keep.append(it)
	items = keep


## 칠해진 몫 (0~1): 칠해지는 동안 붓 빠르기처럼 처음 빠르고 끝이 느리게.
static func drawn(it: Dictionary) -> float:
	var on := float(it["life"]) * float(it["on"])
	return 1.0 if on <= 0.0 else ease(clampf(float(it["age"]) / on, 0.0, 1.0), 0.4)


## 마른 몫 (0~1): 삶의 끝 dry 몫 동안 0 → 1.
static func dried(it: Dictionary) -> float:
	var life := float(it["life"])
	var dry := life * float(it["dry"])
	return 0.0 if dry <= 0.0 else clampf((float(it["age"]) - (life - dry)) / dry, 0.0, 1.0)


## 띠 굵기 모양 (t: 붓이 닿은 쪽 0 → 빠지는 끝 1, 적장 그림 규칙 12-21): 눌러 들어가 굵게 시작해 바늘처럼 빠진다 (굵은 곳:가는 곳 ≥ 3:1).
static func taper(t: float) -> float:
	return smoothstep(0.0, 0.1, t) * pow(1.0 - t, 1.3) * 1.25


## 그어짐 차례 (먹 → 색 → 빛): 칠해진 몫 k에서 겹 pass(0 먹, 1 색, 2 빛)의 세기.
static func layer_k(pass_i: int, k: float) -> float:
	return [1.0, smoothstep(0.2, 0.6, k), smoothstep(0.6, 1.0, k)][pass_i]


## 획을 batch에 (BrushStrip: 띠, 번짐은 stamp). 먹 → 색 → 빛 차례로 같은 묶음. alpha = 단계 세기(0~1).
func paint(b: BrushStrip, alpha: float) -> void:
	for pass_i in 3:
		for it in items:
			var dr := dried(it)
			var k := drawn(it)
			if pass_i == 2:
				_sparks(b, it, alpha * layer_k(2, k) * (1.0 - dr))
				continue
			if bool(it["pt"]):
				if pass_i == 0:
					_painted(b, it, alpha, k, dr)
				continue
			var col: Color = it["ink"] if pass_i == 0 else it["core"]
			if col.a <= 0.0:
				continue
			var c := Color(col, col.a * alpha * layer_k(pass_i, k) * (1.0 - 0.5 * dr))
			var wk := 1.0 if pass_i == 0 else float(it["cw"])
			if bool(it["wash"]):
				var r := float(it["len"]) * 0.5 * (0.4 + 0.6 * k) * (1.0 + 0.4 * dr) * wk  # 마르며 더 퍼진다
				b.stamp(Transform2D(float(it["sd"]), it["p"]), Rect2(-r, -r, r * 2.0, r * 2.0), Color(c, c.a * (1.0 - dr)))
			else:
				var pieces := maxi(int(it["dash"]), 1)
				for pc in pieces:
					var t0 := float(pc) / pieces
					var t1 := t0 + (1.0 / pieces) * (1.0 - (float(it["dgap"]) if pieces > 1 else 0.0))
					_strip(b, it, t0, t1, float(it["w"]) * wk, c, dr)


## 띠 한 토막 (지나온 길의 t0~t1 몫): 마르면 가는 끝부터 끊겨 사라진다 (굵기에서 마른 몫만큼 빼서 0 아래는 끊김).
func _strip(b: BrushStrip, it: Dictionary, t0: float, t1: float, w: float, c: Color, dr: float) -> void:
	var tr: PackedVector2Array = (it["trail"] as PackedVector2Array).duplicate()
	tr.append(it["p"])
	if tr.size() < 2:
		return
	const N := 6
	b.cut()
	for i in N:
		var t := float(i) / float(N - 1)
		var u := lerpf(t0, t1, t)
		var p := _at(tr, u)
		var d := (_at(tr, minf(u + 0.05, 1.0)) - _at(tr, maxf(u - 0.05, 0.0))).normalized()
		var half := d.orthogonal() * maxf(w * 0.5 * taper(t) - w * 0.5 * dr, 0.0)
		b.pair(p + half, p - half, t, c, c)


## 그린 그림 띠: 폭은 같고(굵기는 그림이), 그림 머리(+x 0)부터 칠해진 몫만큼 보이고, 마르면 가는 끝부터 잘린다.
## 색: 먹(ink)에서 core 쪽으로 칠해지며 물든다 (회색 명도 그림 × 색 = 어두운 곳은 먹, 밝은 곳은 원소색).
func _painted(b: BrushStrip, it: Dictionary, alpha: float, k: float, dr: float) -> void:
	var tr: PackedVector2Array = (it["trail"] as PackedVector2Array).duplicate()
	tr.append(it["p"])
	var end := minf(k, 1.0 - 0.85 * dr)
	if tr.size() < 2 or end <= 0.02:
		return
	var ink: Color = it["ink"]
	var c := ink.lerp(it["core"], layer_k(1, k))
	c.a = ink.a * alpha * (1.0 - 0.4 * dr)
	const N := 7
	b.cut()
	for i in N:
		var u := end * float(i) / float(N - 1)
		var p := _at(tr, u)
		var d := (_at(tr, minf(u + 0.05, 1.0)) - _at(tr, maxf(u - 0.05, 0.0))).normalized()
		var half := d.orthogonal() * float(it["w"]) * 0.5
		b.pair(p + half, p - half, u, c, c)


## 길 위 u(0 = 처음 마디, 1 = 지금 자리) 자리.
static func _at(tr: PackedVector2Array, u: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * float(tr.size() - 1)
	var i := mini(int(x), tr.size() - 2)
	return tr[i].lerp(tr[i + 1], x - float(i))


## 불똥 점: 획 끝(지금 자리) 둘레에 짧은 점 획 (빛 겹, 같은 묶음).
func _sparks(b: BrushStrip, it: Dictionary, a: float) -> void:
	var offs: PackedVector2Array = it["sp"]
	if offs.is_empty() or a <= 0.0:
		return
	var col: Color = it["spark"]
	var sz := float(it["sps"])
	for o in offs:
		var p: Vector2 = (it["p"] as Vector2) + o
		b.cut()
		b.pair(p + Vector2(-sz * 0.5, 0.0), p + Vector2(sz * 0.5, 0.0), 0.0, Color(col, col.a * a), Color(col, col.a * a))
		b.pair(p + Vector2(-sz * 0.2, -sz), p + Vector2(sz * 0.2, -sz), 1.0, Color(col, col.a * a), Color(col, col.a * a))


## 바닥 조각을 batch에 들쭉날쭉 덩어리로 (len = 반지름, cw = 안쪽 몫): 칠해지며 번져 커지고, 마르며 옅어진다.
func blobs(b: InkBatch, alpha: float, rough: float, squash: float, to_local: Callable) -> void:
	for pass_i in 2:
		for it in items:
			var col: Color = it["ink"] if pass_i == 0 else it["core"]
			if col.a <= 0.0:
				continue
			var dr := dried(it)
			var r := float(it["len"]) * (0.35 + 0.65 * drawn(it)) * (1.0 if pass_i == 0 else float(it["cw"]))
			var seed := float(int(it["sd"]) * 2 + pass_i) * 1.7  # 모양 열 벌만 (InkBatch 덩어리 모양 저장이 늘지 않게)
			b.blob(to_local.call(it["p"]), r, Color(col, col.a * alpha * (1.0 - dr)), seed, rough, squash)
