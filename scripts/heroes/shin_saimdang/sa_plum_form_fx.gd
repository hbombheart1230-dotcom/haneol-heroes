class_name SaPlumFormFx
extends Node2D
## 매화 변형 그림 (32). 있는 붓 획(가지)과 꽃잎 한 장으로 그때그때 그려 낸다.
## 튐(leap): 휘는 먹빛 가지가 적에서 적으로 그어지고, 가지 끝 셋에서만 꽃이 그 적이 맞는 순간에 활짝 핀다 (크기와 기울기가 저마다). 마지막 타와 함께 다 마른다. 모두 적 아래 층.
## 꽃비(rain): 흩어진 꽃잎이 가장 센 적 머리 위로 빨려 올라가 한 덩이로 돌고, 위가 넓은 깔때기로 쏟아져, 닿는 틀에 먹이 튀고 꽃잎이 바닥을 따라 낮게 퍼진다. 몸 앞을 지나는 것은 쏟아지는 0.1초뿐.

const PINK := SaPlumBrush.PINK
const PALE := SaPlumBrush.PALE
const FLOWER := 140.0
const BLOOMS: Array[Vector3] = [Vector3(1.2, 0.95, -0.35), Vector3(0.9, 0.62, 0.6), Vector3(0.68, 0.78, -0.9)]  ## 꽃 셋 (크기, 납작한 몫, 기운 각): 붙인 듯 같은 꽃이 되지 않게
const OPEN := 0.11       ## 꽃이 벌어지는 초: 맞는 순간에 다 핀다
const LEAP_DRY := 0.3    ## 마지막 타 뒤 가지와 꽃이 마르는 초
const DRY := 0.45
const KNOTS := 4           ## 가지 하나의 마디
const PETALS := 130
const BALL := 45.0         ## 머리 위 덩이의 반지름
const COLUMN := 34.0       ## 깔때기 아래 폭의 절반 (위는 MOUTH배)
const MOUTH := 2.8
const DROP := 0.12         ## 꽃잎 하나가 쏟아지는 초
const SPLASH := 270.0      ## 바닥에서 튀는 끝

var _hops: Array[Dictionary] = []  ## {ref 갈 적, back 앞 마디의 번호 (-1 = 매화 가운데), hop 몇 번째, turn, bloom 몇째 꽃 (-1 = 없음), kinks 마디의 꺾임, at 꽃이 필 자리, from}
var _drops: Array[Dictionary] = []  ## 꽃비의 꽃잎 {from 흩어져 있던 자리, ball 덩이 속 자리 (단위 원), late 쏟아지는 차례 0~1, side 기둥 속 옆자리, far 튀는 자리, turn, size}
var spot: FoeSpot
var _t := 0.0
var _last := 0.0  ## 튐: 마지막 타의 때
var _bark: Node2D
var _low: Node2D
var _under := SaBrushBatch.new()
var _over := SaBrushBatch.new()


static func leap(ctx: SkillContext, center: Vector2, hops: Array) -> SaPlumFormFx:
	var n := _make(ctx, center)
	if n == null:
		return null
	for h: Array in hops:
		var kinks := PackedFloat32Array()
		for i in KNOTS - 1:
			kinks.append(VfxRng.range_f(0.05, 0.1) * (1.0 if (i + n._hops.size()) % 2 == 0 else -1.0))
		n._hops.append({"ref": weakref(h[1]), "back": int(h[3]), "hop": int(h[2]), "turn": VfxRng.range_f(0.0, TAU), "bloom": -1,
			"kinks": kinks, "at": (MetaRef.valid(h[1]) as Enemy).global_position - center, "from": Vector2.ZERO})
	var ends := tips(hops)
	for i in ends.size():
		n._hops[ends[i]]["bloom"] = i
	for h: Array in hops:
		n._last = maxf(n._last, PlumForms.HOP * (float(h[2]) + 1.0))
	return n


## 꽃이 필 자리 (순수, 시험): 더 뻗지 않는 가지 끝 가운데 서로 가장 먼 셋까지.
static func tips(hops: Array) -> PackedInt32Array:
	var left := range(hops.size()).filter(func(i: int) -> bool: return hops.all(func(h: Array) -> bool: return int(h[3]) != i))
	var at := func(i: int) -> Vector2: return (hops[i][1] as Enemy).global_position
	var out := PackedInt32Array()
	while out.size() < BLOOMS.size() and not left.is_empty():
		var best: int = left[0]
		var far := -1.0
		for i: int in left:
			var near := INF
			for o in out:
				near = minf(near, (at.call(i) as Vector2).distance_to(at.call(o)))
			if near > far and near < INF:
				far = near
				best = i
		out.append(best)
		left.erase(best)
	return out


static func rain(ctx: SkillContext, p_spot: FoeSpot, center: Vector2) -> SaPlumFormFx:
	var n := _make(ctx, p_spot.at)
	if n == null:
		return null
	n.spot = p_spot
	for i in PETALS:
		var way := TAU * i / PETALS
		var side := VfxRng.range_f(-1.0, 1.0)
		n._drops.append({"from": center - n.global_position + Vector2.from_angle(way * 7.0) * VfxRng.range_f(90.0, 300.0), "ball": Vector2.from_angle(VfxRng.range_f(0.0, TAU)) * sqrt(VfxRng.f()),
			"late": float(i) / PETALS, "side": side * (1.0 if i % 11 else 3.2), "far": Vector2.from_angle(way * 11.0) * VfxRng.range_f(0.5, 1.0), "turn": VfxRng.range_f(0.0, TAU), "size": 55.0 * VfxRng.range_f(0.6, 1.3)})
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
	if spot:
		_pour()
	for c: CanvasItem in [self, _bark, _low]:
		c.queue_redraw()


func life() -> float:
	return PlumForms.RAIN[-1] + DRY + 0.15 if spot else _last + 0.05 + LEAP_DRY


func _dry() -> float:
	var time := DRY if spot else LEAP_DRY
	return clampf((_t - life() + time) / time, 0.0, 1.0)


func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	if spot:
		b.splat(Vector2(0.0, spot.half * 0.45), Vector2(330.0, 210.0), 0.4, _t - PlumForms.RAIN[-1] + 0.02, Color(SaBrushBatch.INK, 0.9))
		b.flush(_bark, SaBrushBatch.SPLAT)
		return
	for h in _hops:
		var k := clampf((_t - PlumForms.HOP * float(h["hop"])) / PlumForms.HOP, 0.0, 1.0)
		if k > 0.0:
			_branch(b, h, k, 1.0)  # 마지막 타까지 또렷하게 있다가 뿌리부터 함께 마른다
	b.flush(_bark, SaBrushBatch.STREAK)


func _paint_low() -> void:
	if spot:
		_under.flush(_low, SaPlumBrush.PETAL)
		return
	var b := SaBrushBatch.new()
	for h in _hops:
		if int(h["bloom"]) >= 0:
			_bloom(b, h, _t - PlumForms.HOP * (float(h["hop"]) + 1.0) + OPEN)
	b.flush(_low, SaPlumBrush.PETAL)


## 휘는 가지 하나와 굽은 자리의 잔가지. 뒤로 갈수록 가늘다.
func _branch(b: SaBrushBatch, h: Dictionary, k: float, a: float) -> void:
	var from: Vector2 = h["from"]
	var go: Vector2 = (h["at"] as Vector2) - from
	var kinks: PackedFloat32Array = h["kinks"]
	var thick := 46.0 * pow(0.8, float(h["hop"]))
	var knots := PackedVector2Array([from])
	for i in range(1, KNOTS + 1):
		knots.append(from + go * (float(i) / KNOTS) + (go.orthogonal() * kinks[i - 1] if i < KNOTS else Vector2.ZERO))
	SaPlumBrush.branch(b, knots, thick, a, _dry(), k, SaPlumBrush.INK_BARK)
	for i in range(1, KNOTS):
		var out := clampf((k - float(i) / KNOTS) * 3.0, 0.0, 1.0)
		SaPlumBrush.twig(b, knots[i], (knots[i] - knots[i - 1]).rotated(0.7 * signf(kinks[i - 1])) * 0.8, signf(kinks[i - 1]), thick * lerpf(0.55, 0.2, float(i) / KNOTS), a, _dry(), out, SaPlumBrush.INK_BARK)


## 꽃 하나: 맞는 순간에 활짝. 크기·납작함·기울기는 BLOOMS대로 저마다.
func _bloom(b: SaBrushBatch, h: Dictionary, age: float) -> void:
	var look := BLOOMS[int(h["bloom"])]
	SaPlumBrush.bloom(b, h["at"], FLOWER * look.x, h["turn"], look.y, clampf(age / OPEN, 0.0, 1.0), _dry(), 1.0, look.z)


## 머리 위 덩이의 반지름
const COLUMN := 34.0       ## 깔때기 아래 폭의 절반 (위는 MOUTH배)
const MOUTH := 2.8
const DROP := 0.12         ## 꽃잎 하나가 쏟아지는 초
const SPLASH := 270.0      ## 바닥에서 튀는 끝

var _hops: Array[Dictionary] = []  ## {ref 갈 적, back 앞 마디의 번호 (-1 = 매화 가운데), hop 몇 번째, turn, bloom 몇째 꽃 (-1 = 없음), kinks 마디의 꺾임, at 꽃이 필 자리, from}
var _drops: Array[Dictionary] = []  ## 꽃비의 꽃잎 {from 흩어져 있던 자리, ball 덩이 속 자리 (단위 원), late 쏟아지는 차례 0~1, side 기둥 속 옆자리, far 튀는 자리, turn, size}
var spot: FoeSpot
var _t := 0.0
var _last := 0.0  ## 튐: 마지막 타의 때
var _bark: Node2D
var _low: Node2D
var _under := SaBrushBatch.new()
var _over := SaBrushBatch.new()


static func leap(ctx: SkillContext, center: Vector2, hops: Array) -> SaPlumFormFx:
	var n := _make(ctx, center)
	if n == null:
		return null
	for h: Array in hops:
		var kinks := PackedFloat32Array()
		for i in KNOTS - 1:
			kinks.append(VfxRng.range_f(0.05, 0.1) * (1.0 if (i + n._hops.size()) % 2 == 0 else -1.0))
		n._hops.append({"ref": weakref(h[1]), "back": int(h[3]), "hop": int(h[2]), "turn": VfxRng.range_f(0.0, TAU), "bloom": -1,
			"kinks": kinks, "at": (MetaRef.valid(h[1]) as Enemy).global_position - center, "from": Vector2.ZERO})
	var ends := tips(hops)
	for i in ends.size():
		n._hops[ends[i]]["bloom"] = i
	for h: Array in hops:
		n._last = maxf(n._last, PlumForms.HOP * (float(h[2]) + 1.0))
	return n


## 꽃이 필 자리 (순수, 시험): 더 뻗지 않는 가지 끝 가운데 서로 가장 먼 셋까지.
static func tips(hops: Array) -> PackedInt32Array:
	var left := range(hops.size()).filter(func(i: int) -> bool: return hops.all(func(h: Array) -> bool: return int(h[3]) != i))
	var at := func(i: int) -> Vector2: return (hops[i][1] as Enemy).global_position
	var out := PackedInt32Array()
	while out.size() < BLOOMS.size() and not left.is_empty():
		var best: int = left[0]
		var far := -1.0
		for i: int in left:
			var near := INF
			for o in out:
				near = minf(near, (at.call(i) as Vector2).distance_to(at.call(o)))
			if near > far and near < INF:
				far = near
				best = i
		out.append(best)
		left.erase(best)
	return out


static func rain(ctx: SkillContext, p_spot: FoeSpot, center: Vector2) -> SaPlumFormFx:
	var n := _make(ctx, p_spot.at)
	if n == null:
		return null
	n.spot = p_spot
	for i in PETALS:
		var way := TAU * i / PETALS
		var side := VfxRng.range_f(-1.0, 1.0)
		n._drops.append({"from": center - n.global_position + Vector2.from_angle(way * 7.0) * VfxRng.range_f(90.0, 300.0), "ball": Vector2.from_angle(VfxRng.range_f(0.0, TAU)) * sqrt(VfxRng.f()),
			"late": float(i) / PETALS, "side": side * (1.0 if i % 11 else 3.2), "far": Vector2.from_angle(way * 11.0) * VfxRng.range_f(0.5, 1.0), "turn": VfxRng.range_f(0.0, TAU), "size": 55.0 * VfxRng.range_f(0.6, 1.3)})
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
	if spot:
		_pour()
	for c: CanvasItem in [self, _bark, _low]:
		c.queue_redraw()


func life() -> float:
	return PlumForms.RAIN[-1] + DRY + 0.15 if spot else _last + 0.05 + LEAP_DRY


func _dry() -> float:
	var time := DRY if spot else LEAP_DRY
	return clampf((_t - life() + time) / time, 0.0, 1.0)


func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	if spot:
		b.splat(Vector2(0.0, spot.half * 0.45), Vector2(330.0, 210.0), 0.4, _t - PlumForms.RAIN[-1] + 0.02, Color(SaBrushBatch.INK, 0.9))
		b.flush(_bark, SaBrushBatch.SPLAT)
		return
	for h in _hops:
		var k := clampf((_t - PlumForms.HOP * float(h["hop"])) / PlumForms.HOP, 0.0, 1.0)
		if k > 0.0:
			_branch(b, h, k, 1.0)  # 마지막 타까지 또렷하게 있다가 뿌리부터 함께 마른다
	b.flush(_bark, SaBrushBatch.STREAK)


func _paint_low() -> void:
	if spot:
		_under.flush(_low, SaPlumBrush.PETAL)
		return
	var b := SaBrushBatch.new()
	for h in _hops:
		if int(h["bloom"]) >= 0:
			_bloom(b, h, _t - PlumForms.HOP * (float(h["hop"]) + 1.0) + OPEN)
	b.flush(_low, SaPlumBrush.PETAL)


## 휘는 가지 하나와 굽은 자리의 잔가지. 뒤로 갈수록 가늘다.
func _branch(b: SaBrushBatch, h: Dictionary, k: float, a: float) -> void:
	var from: Vector2 = h["from"]
	var go: Vector2 = (h["at"] as Vector2) - from
	var kinks: PackedFloat32Array = h["kinks"]
	var thick := 46.0 * pow(0.8, float(h["hop"]))
	var knots := PackedVector2Array([from])
	for i in range(1, KNOTS + 1):
		knots.append(from + go * (float(i) / KNOTS) + (go.orthogonal() * kinks[i - 1] if i < KNOTS else Vector2.ZERO))
	SaPlumBrush.branch(b, knots, thick, a, _dry(), k, SaPlumBrush.INK_BARK)
	for i in range(1, KNOTS):
		var out := clampf((k - float(i) / KNOTS) * 3.0, 0.0, 1.0)
		SaPlumBrush.twig(b, knots[i], (knots[i] - knots[i - 1]).rotated(0.7 * signf(kinks[i - 1])) * 0.8, signf(kinks[i - 1]), thick * lerpf(0.55, 0.2, float(i) / KNOTS), a, _dry(), out, SaPlumBrush.INK_BARK)


## 꽃 하나: 뿌리에서 먼 꽃일수록 천천히 벌어진다. 크기·돌림·기울기는 저마다.
func _bloom(b: SaBrushBatch, h: Dictionary, age: float) -> void:
	SaPlumBrush.bloom(b, h["at"], FLOWER * float(h["size"]), h["turn"], h["squash"], clampf(age / (0.12 + 0.07 * float(h["hop"])), 0.0, 1.0), _dry())


## 머리 위 덩이의 가운데 (적 몸 크기대로).
func ball_at() -> Vector2:
	return Vector2(0.0, -3.4 * (spot.half - PlumForms.ROOM) - 60.0)


## 꽃비의 꽃잎들: 빨려 올라 돌고 → 기둥으로 쏟아지고 → 바닥을 따라 튄다. 적 아래 층(_under)과 위 층(_over)의 몫을 한 번에 셈한다.
func _pour() -> void:
	_under = SaBrushBatch.new()
	_over = SaBrushBatch.new()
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
		var long := 1.0
		if _t < leave:  # 저마다 휘어 올라가 덩이로 돈다
			var k := clampf((_t - 0.08 * float(d["late"])) / 0.27, 0.0, 1.0)
			var swirl := (d["ball"] as Vector2).rotated(_t * 13.0) * Vector2(BALL, BALL * 0.8)
			at = SaBrushBatch.along(SaBrushBatch.arc(d["from"], top + swirl, 0.3, 8), k * k)
			turn += _t * 9.0
			over = k > 0.85  # 덩이는 머리 위라 몸을 덮지 않는다
		elif _t < leave + DROP:
			var k := (_t - leave) / DROP
			at = top.lerp(feet, pow(k, 1.5)) + Vector2(float(d["side"]) * COLUMN * lerpf(MOUTH, 1.0, sqrt(k)), 0.0)
			turn += k * 2.0
			if float(d["late"]) < 0.3:  # 앞선 꽃잎은 떨어지는 쪽으로 살짝 흐른다
				long = 1.7
				turn = PI * 0.5
				a = 0.7
			over = at.y < top.y * 0.75 or _t >= hit - 0.1  # 몸 앞을 지나는 것은 닿기 전 0.1초뿐
		else:
			var k := clampf((_t - leave - DROP) / 0.36, 0.0, 1.0)
			at = feet + (d["far"] as Vector2) * Vector2(SPLASH, SPLASH * 0.55) * (1.0 - pow(1.0 - k, 4.0)) - Vector2(0.0, 20.0 * sin(k * PI))
			turn += k * 5.0
			size *= 1.15
			a = 1.0 - _dry()
		(_over if over else _under).piece(at, Vector2(long, 0.85) * size, turn, Color(PINK if i % 3 != 0 else PALE, a))


func _draw() -> void:
	_over.flush(self, SaPlumBrush.PETAL)
