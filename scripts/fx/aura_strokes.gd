class_name AuraStrokes
extends RefCounted
## 거인 기운 붓 획 목록 (GiantAura·GiantAuraGround·GiantAuraEdge 공용, 순수 계산): 사임당식 삶 — 칠해짐(길이가 0에서 자람) → 머묾 →
## 마름 (옅어지며 꼬리부터 갉아짐). 무작위는 VfxRng (시뮬 결정성). 그리기는 한 묶음 (InkBatch) = 그리기 호출 1.

## {p, v, age, life, on, dry, len, w, ink, core, cw} (+ 돌기: oc, r, th, spin, rise, sq, y).
var items: Array[Dictionary] = []
var _due: float = 0.0


## level(0~1)만큼 set.rate로 이번 틱에 낼 획 수 (모자란 몫은 다음 틱으로).
func due(s: AuraStrokeSet, level: float, delta: float) -> int:
	if s == null or level <= 0.0:
		_due = 0.0
		return 0
	_due += s.rate * level * delta
	var n := int(_due)
	_due -= n
	return n


## 곧게 나아가는 획 하나 (dir = 나아갈 쪽, 길이 0이면 s.speed 쪽). unit = 몸 크기 단위.
func add(s: AuraStrokeSet, at: Vector2, unit: float, dir: Vector2 = Vector2.ZERO) -> void:
	if items.size() >= s.max_count:
		return
	var sp := s.speed.length() if dir != Vector2.ZERO else 1.0
	var d := (dir.normalized() * sp if dir != Vector2.ZERO else s.speed).rotated(VfxRng.range_f(-s.spread, s.spread))
	var it := _base(s, unit)
	it["p"] = at + Vector2(VfxRng.range_f(-1.0, 1.0), VfxRng.range_f(-1.0, 1.0)) * s.jitter * unit
	it["v"] = d * unit
	items.append(it)


## 가운데 oc를 도는 획 하나 (눈 소용돌이): 반지름 r에서 th부터 spin으로 돌며 rise로 오른다. 나아가는 쪽 = 도는 쪽.
func add_orbit(s: AuraStrokeSet, oc: Vector2, r: float, th: float, spin: float, rise: float, squash: float, unit: float) -> void:
	if items.size() >= s.max_count:
		return
	var it := _base(s, unit)
	it.merge({"oc": oc, "r": r, "th": th, "spin": spin, "rise": rise * unit, "sq": squash, "y": 0.0})
	_orbit(it)
	items.append(it)


func _base(s: AuraStrokeSet, unit: float) -> Dictionary:
	var k := VfxRng.range_f(0.75, 1.25)
	return {"p": Vector2.ZERO, "v": Vector2.ZERO, "age": 0.0, "life": s.life * VfxRng.range_f(0.8, 1.2),
		"on": s.on_frac, "dry": s.dry_frac, "len": s.length * unit * k, "w": s.width * unit * k,
		"ink": s.ink, "core": s.core, "cw": s.core_width, "sd": VfxRng.range_i(0, 5)}


func _orbit(it: Dictionary) -> void:
	var th: float = it["th"]
	var r: float = it["r"]
	var sq: float = it["sq"]
	it["p"] = (it["oc"] as Vector2) + Vector2(cos(th) * r, sin(th) * r * sq - float(it["y"]))
	it["v"] = Vector2(-sin(th) * r, cos(th) * r * sq) * float(it["spin"]) - Vector2(0.0, it["rise"])


## 나이 들기·움직이기, 다 마른 획은 뺀다.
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
			it["p"] = (it["p"] as Vector2) + (it["v"] as Vector2) * delta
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


## 획을 batch에 붓 획 그림(InkPaint.STROKE)으로 넣는다: 머리 = 지금 자리, 꼬리는 지나온 쪽. alpha = 단계 세기(0~1).
## 바깥 먹 다음 안쪽 빛 (같은 묶음).
func stamp(b: InkBatch, alpha: float, offset: Vector2 = Vector2.ZERO) -> void:
	for pass_i in 2:
		for it in items:
			var col: Color = it["ink"] if pass_i == 0 else it["core"]
			if col.a <= 0.0:
				continue
			var dr := dried(it)
			var l := float(it["len"]) * drawn(it)
			var w := float(it["w"]) * (1.0 - 0.4 * dr) * (1.0 if pass_i == 0 else float(it["cw"]))
			if l < 0.5:
				continue
			var v: Vector2 = it["v"]
			var dir := v.normalized() if v.length_squared() > 0.0001 else Vector2.UP
			var head: Vector2 = (it["p"] as Vector2) + offset
			var tail := head - dir * l * (1.0 - 0.55 * dr)  # 마르며 꼬리부터 갉아짐
			var mid := (head + tail) * 0.5
			var len_now := head.distance_to(tail)
			b.stamp(Transform2D(dir.angle(), mid), Rect2(Vector2(-len_now, -w) * 0.5, Vector2(len_now, w)),
				Color(col, col.a * alpha * (1.0 - dr)))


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
