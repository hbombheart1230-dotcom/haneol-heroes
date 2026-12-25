class_name SaPlumFormFx
extends Node2D
## 매화 변형 그림 (32). 있는 붓 획(가지)과 꽃잎 한 장으로 그때그때 그려 낸다.
## 튐(leap): 마디마다 꺾인 먹 가지가 적에서 적으로 그어지고, 닿은 적 뒤에서 다섯 꽃잎이 벌어진다. 모두 적 아래 층.
## 꽃비(rain): 흩어진 꽃잎이 가장 센 적 머리 위로 빨려 올라가 한 덩이로 돌고, 기둥 하나로 쏟아져 바닥을 따라 사방으로 튄다. 몸 앞을 지나는 것은 쏟아지는 0.1초뿐.

const PETAL := preload("res://assets/vfx/plum_petal.png")
const PINK := Color(1.9, 1.45, 1.65)
const PALE := Color(2.3, 2.0, 2.1)
const BARK := Color(0.17, 0.08, 0.2)
const FLOWER := 160.0
const DRY := 0.45
const KNOTS := 4           ## 가지 하나의 마디
const PETALS := 130
const BALL := 45.0         ## 머리 위 덩이의 반지름
const COLUMN := 36.0       ## 기둥 폭의 절반
const DROP := 0.12         ## 꽃잎 하나가 쏟아지는 초
const SPLASH := 270.0      ## 바닥에서 튀는 끝

var _hops: Array[Dictionary] = []  ## {ref 갈 적, back 앞 꽃의 번호 (-1 = 매화 가운데), hop 몇 번째, turn, size, squash, kinks 마디의 꺾임, at 꽃이 필 자리, from}
var _drops: Array[Dictionary] = []  ## 꽃비의 꽃잎 {from 흩어져 있던 자리, ball 덩이 속 자리 (단위 원), late 쏟아지는 차례 0~1, side 기둥 속 옆자리, far 튀는 자리, turn, size}
var spot: FoeSpot
var _t := 0.0
var _bark: Node2D
var _low: Node2D


static func leap(ctx: SkillContext, center: Vector2, hops: Array) -> SaPlumFormFx:
	var n := _make(ctx, center)
	if n == null:
		return null
	for h: Array in hops:
		var kinks := PackedFloat32Array()
		for i in KNOTS - 1:
			kinks.append(VfxRng.range_f(0.07, 0.15) * (1.0 if (i + n._hops.size()) % 2 == 0 else -1.0))
		n._hops.append({"ref": weakref(h[1]), "back": int(h[3]), "hop": int(h[2]), "turn": VfxRng.range_f(0.0, TAU), "size": VfxRng.range_f(0.7, 1.2), "squash": VfxRng.range_f(0.72, 1.0),
			"kinks": kinks, "at": (h[1] as Enemy).global_position - center, "from": Vector2.ZERO})
	return n


static func rain(ctx: SkillContext, p_spot: FoeSpot, center: Vector2) -> SaPlumFormFx:
	var n := _make(ctx, p_spot.at)
	if n == null:
		return null
	n.spot = p_spot
	for i in PETALS:
		var way := TAU * i / PETALS
		var side := VfxRng.range_f(-1.0, 1.0)
		n._drops.append({"from": center - n.global_position + Vector2.from_angle(way * 7.0) * VfxRng.range_f(90.0, 300.0), "ball": Vector2.from_angle(VfxRng.range_f(0.0, TAU)) * sqrt(VfxRng.f()),
			"late": float(i) / PETALS, "side": side * absf(side), "far": Vector2.from_angle(way * 11.0) * VfxRng.range_f(0.5, 1.0), "turn": VfxRng.range_f(0.0, TAU), "size": VfxRng.range_f(42.0, 64.0)})
	return n


static func _make(ctx: SkillContext, at: Vector2) -> SaPlumFormFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaPlumFormFx.new()
	ctx.add_to_world(n, at)
	n.z_index = 6
	n._bark = Node2D.new()
	n._low = Node2D.new()
	for c: Node2D in [n._bark, n._low]:  # 가지가 먼저, 꽃잎이 그 위 (둘 다 적 아래)
		n.add_child(c)
		SaBrushBatch.under(c)
	n._bark.draw.connect(n._paint_bark)
	n._low.draw.connect(n._paint_low)
	return n


func _process(delta: float) -> void:
	_t += delta
	if spot and _t <= PlumForms.RAIN[-1]:
		global_position = spot.at
	for h in _hops:  # 꽃이 피는 순간까지 적을 따라가고, 핀 자리에 남는다
		var en := (h["ref"] as WeakRef).get_ref() as Enemy
		if en and _t <= PlumForms.HOP * (float(h["hop"]) + 1.0):
			h["at"] = en.global_position + Vector2(0, -26) - global_position
		if int(h["back"]) >= 0:
			h["from"] = _hops[int(h["back"])]["at"]
	if _t >= life():
		queue_free()
		return
	for c: CanvasItem in [self, _bark, _low]:
		c.queue_redraw()


func life() -> float:
	return (PlumForms.RAIN[-1] if spot else PlumForms.HOP * (PlumForms.HOPS + 1) + 0.25) + DRY + 0.15


func _dry() -> float:
	return clampf((_t - life() + DRY) / DRY, 0.0, 1.0)


func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	var a := 1.0 - _dry()
	for h in _hops:
		var k := clampf((_t - PlumForms.HOP * float(h["hop"])) / PlumForms.HOP, 0.0, 1.0)
		if k > 0.0:
			_branch(b, h, k, Color(BARK, a))
	b.flush(_bark, SaBrushBatch.LINE)


func _paint_low() -> void:
	var b := SaBrushBatch.new()
	for h in _hops:
		_bloom(b, h, _t - PlumForms.HOP * (float(h["hop"]) + 1.0))
	if spot:
		_pour(b, true)
	b.flush(_low, PETAL)


## 마디마다 꺾인 가지 하나: 갈라진 뿌리에서 뾰족한 끝까지 붓 획 한 번 (뒤로 갈수록 가늘다). 꺾인 자리에서 잔가지가 난다.
func _branch(b: SaBrushBatch, h: Dictionary, k: float, c: Color) -> void:
	var a: Vector2 = h["from"]
	var go: Vector2 = (h["at"] as Vector2) - a
	var kinks: PackedFloat32Array = h["kinks"]
	var thick := 36.0 * pow(0.8, float(h["hop"]))
	var way := PackedVector2Array([a])
	var knots := PackedVector2Array([a])
	for i in range(1, KNOTS + 1):
		var to := a + go * (float(i) / KNOTS)
		if i < KNOTS:
			to += go.orthogonal() * kinks[i - 1]
		var was := knots[-1]
		way.append(was.lerp(to, 0.12))  # 꺾이는 자리 앞뒤로 점을 두어 먹이 찢기지 않게
		way.append(was.lerp(to, 0.88))
		knots.append(to)
	way.append(knots[-1])
	b.ribbon(way, thick, c, _dry() * 0.7, k)
	for i in range(1, KNOTS):
		var out := clampf((k - float(i) / KNOTS) * 3.0, 0.0, 1.0)
		if out > 0.0:
			var twig := (knots[i] - knots[i - 1]).rotated(0.75 * signf(kinks[i - 1])) * 0.55
			b.ribbon(PackedVector2Array([knots[i], knots[i] + twig * 0.5, knots[i] + twig]), thick * 0.4, c, _dry() * 0.7, out)


## 꽃 하나: 꽃잎 다섯이 벌어지고 (뿌리에서 먼 꽃일수록 천천히), 끝에서 바깥으로 흩어진다. 크기·돌림·기울기는 저마다.
func _bloom(b: SaBrushBatch, h: Dictionary, age: float) -> void:
	if age <= 0.0:
		return
	var slow := 0.12 + 0.07 * float(h["hop"])
	var open := clampf(age / slow, 0.0, 1.0)
	var pop := sqrt(open)
	open = open + 0.25 * sin(open * PI)
	var size: float = FLOWER * float(h["size"])
	var turn: float = h["turn"]
	var flat := Vector2(1.0, float(h["squash"]))
	var gone := _dry()
	for i in 5:
		var way := turn + TAU * i / 5.0
		var spread := Vector2.from_angle(way) * flat
		b.piece((h["at"] as Vector2) + spread * size * (0.27 * open + 0.7 * gone), Vector2(0.62, 0.3 + 0.22 * open) * size * pop * lerpf(0.8, 1.0, spread.length()), way + gone * 2.0, Color(PINK if i % 2 == 0 else PALE, 1.0 - gone))


## 머리 위 덩이의 가운데 (적 몸 크기대로).
func ball_at() -> Vector2:
	return Vector2(0.0, -3.4 * (spot.half - PlumForms.ROOM) - 60.0)


## 꽃비의 꽃잎들: 빨려 올라 돌고 → 기둥으로 쏟아지고 → 바닥을 따라 튄다. low = 적 아래 층의 몫.
func _pour(b: SaBrushBatch, low: bool) -> void:
	var top := ball_at()
	var hit := PlumForms.RAIN[-1]
	var feet := Vector2(0.0, spot.half * 0.45)
	for i in _drops.size():
		var d := _drops[i]
		var leave := PlumForms.POUR + (hit - PlumForms.POUR - DROP) * float(d["late"])
		var turn: float = d["turn"]
		var size: float = d["size"]
		var at: Vector2
		var a := 1.0
		var over := false
		if _t < leave:  # 저마다 휘어 올라가 덩이로 돈다
			var k := clampf((_t - 0.08 * float(d["late"])) / 0.27, 0.0, 1.0)
			var swirl := (d["ball"] as Vector2).rotated(_t * 13.0) * Vector2(BALL, BALL * 0.8)
			at = SaBrushBatch.along(SaBrushBatch.arc(d["from"], top + swirl, 0.3, 8), k * k)
			turn += _t * 9.0
			over = k > 0.85  # 덩이는 머리 위라 몸을 덮지 않는다
		elif _t < leave + DROP:
			var k := (_t - leave) / DROP
			at = top.lerp(feet, k * k) + Vector2(float(d["side"]) * COLUMN * (0.7 + 0.5 * k), 0.0)
			turn += k * 2.0
			over = at.y < top.y * 0.75 or _t >= hit - 0.1  # 몸 앞을 지나는 것은 닿기 전 0.1초뿐
		else:
			var k := clampf((_t - leave - DROP) / 0.34, 0.0, 1.0)
			at = feet + (d["far"] as Vector2) * Vector2(SPLASH, SPLASH * 0.6) * (1.0 - (1.0 - k) * (1.0 - k)) - Vector2(0.0, 34.0 * sin(k * PI))
			turn += k * 5.0
			size *= 1.15
			a = 1.0 - _dry()
		if over != low:
			b.piece(at, Vector2(1.0, 0.85) * size, turn, Color(PINK if i % 3 != 0 else PALE, a))


func _draw() -> void:
	if spot == null:
		return
	var b := SaBrushBatch.new()
	_pour(b, false)
	b.flush(self, PETAL)
