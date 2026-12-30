class_name SaPlumFormFx
extends Node2D
## 매화 변형 그림 (32). 있는 꽃잎 한 장으로 그때그때 그려 낸다.
## 튐(leap): 넓게의 가지 테(PlumTree)에 핀 꽃에서 꽃잎 한 줄기가 떠나 머리 위로 휘어 적에서 적으로 튄다. 꽃잎은 모두 가는 쪽을 보고 맨 앞이 가장 커서 한 획처럼 읽히고, 맞는 순간 가던 쪽으로 터진다. 지나간 길은 먼저 간 것부터 걷히고, 줄기 끝 셋에서만 꽃이 그 적이 맞는 순간에 활짝 핀다 (크기와 기울기가 저마다). 마지막 타와 함께 다 마른다. 날아가는 줄기만 적 위 층.
## 꽃비(rain): 흩어진 꽃잎이 가장 센 적 머리 위로 빨려 올라가 한 덩이로 돌고, 위가 넓은 깔때기로 쏟아져, 닿는 틀에 먹이 튀고 꽃잎이 바닥을 따라 낮게 퍼진다. 몸 앞을 지나는 것은 닿기 전 0.1초뿐 (화면에 맞춰 내려온 덩이는 몸 뒤에서 돈다).

const PINK := SaPlumBrush.PINK
const PALE := SaPlumBrush.PALE
const FLOWER := 140.0
const BLOOMS: Array[Vector3] = [Vector3(1.2, 0.95, -0.35), Vector3(0.9, 0.62, 0.6), Vector3(0.68, 0.78, -0.9)]  ## 꽃 셋 (크기, 납작한 몫, 기운 각): 붙인 듯 같은 꽃이 되지 않게
const OPEN := 0.11       ## 꽃이 벌어지는 초: 맞는 순간에 다 핀다
const LEAP_DRY := 0.2    ## 마지막 타 뒤 꽃이 마르는 초
const STREAM := 6          ## 튀는 줄기 하나의 꽃잎
const STREAM_GAP := 0.17   ## 앞 꽃잎과의 사이 (한 번 튀는 길의 몫)
const STREAM_SIZE := 78.0
const NOSE := PI + 0.35    ## 꽃잎 그림의 넓은 잎이 보는 쪽 (왼쪽 위): 이만큼 되돌려 잎이 앞서고 꼭지가 끌린다
const HEAD := 1.35         ## 맨 앞 꽃잎의 크기 몫: 뒤로 갈수록 가늘어져 한 획처럼 가는 쪽을 가리킨다
const REST := 0.3          ## 지나간 길의 꽃잎이 제 타 뒤에 남는 초 (다음 튐이 읽히게 먼저 간 길부터 걷힌다)
const LEFT := 4            ## 지나간 길에 남는 꽃잎
const PUFF := 5            ## 맞는 순간 가던 쪽으로 터지는 꽃잎 (적 위)
const PUFF_SECS := 0.24
const PUFF_FAN := 2.2      ## 터지는 부채의 폭 (라디안)
const PUFF_FAR := 105.0
const ARC := 0.34          ## 휘어 오르는 높이 (길이의 몫, 끝은 ARC_MAX)
const ARC_MAX := 80.0
const ROOT_NEAR := 90.0    ## 이보다 가까운 꽃에서는 떠나지 않는다 (튄 것이 안 보인다)
const DRY := 0.45
const PETALS := 130
const BALL := 45.0         ## 머리 위 덩이의 반지름
const COLUMN := 24.0       ## 깔때기 아래 폭의 절반 (위는 MOUTH배)
const MOUTH := 2.8
const GATHER := 0.15       ## 모여드는 꽃잎의 처음과 끝 사이: 쏟아지는 동안까지 줄이 이어진다 (한꺼번에 떠나면 그 뒤 싸우는 자리가 빈다)
const RISE := 0.22         ## 꽃잎 하나가 모여드는 초
const VIEW_TOP := 180.0    ## 덩이가 화면 위 끝에서 이만큼은 아래 (위쪽에 선 대장에서도 모이는 것이 보인다)
const DROP := 0.12         ## 마지막 꽃잎이 쏟아지는 초 (먼저 모인 꽃잎은 먼저 떠나 천천히 떨어진다)
const LAND := 0.04         ## 꽃잎이 바닥에 닿는 때의 폭: 거의 한꺼번에 닿아 그때가 맞는 순간
const SPLASH := 270.0      ## 바닥에서 튀는 끝

var _hops: Array[Dictionary] = []  ## {ref 갈 적, back 앞 적의 번호 (-1 = 가지 테의 꽃), hop 몇 번째, turn, bloom 몇째 꽃 (-1 = 없음), at 맞는 자리, from 떠나는 자리}
var _drops: Array[Dictionary] = []  ## 꽃비의 꽃잎 {from 흩어져 있던 자리, ball 덩이 속 자리 (단위 원), late 쏟아지는 차례 0~1, side 기둥 속 옆자리, far 튀는 자리, turn, size}
var spot: FoeSpot
var _t := 0.0
var _last := 0.0  ## 튐: 마지막 타의 때
var _bark: Node2D
var _low: Node2D
var _under := SaBrushBatch.new()
var _over := SaBrushBatch.new()


## roots = 가지 테에 핀 꽃들의 자리 (비면 매화 가운데에서 떠난다).
static func leap(ctx: SkillContext, center: Vector2, hops: Array, roots: PackedVector2Array = PackedVector2Array()) -> SaPlumFormFx:
	var n := _make(ctx, center)
	if n == null:
		return null
	for h: Array in hops:
		var to := (MetaRef.valid(h[1]) as Enemy).global_position
		n._hops.append({"ref": weakref(h[1]), "back": int(h[3]), "hop": int(h[2]), "turn": VfxRng.range_f(0.0, TAU), "bloom": -1, "live": true,
			"at": to - center, "from": root_of(to, center, roots) - center if int(h[3]) < 0 else Vector2.ZERO})
	var ends := tips(hops)
	for i in ends.size():
		n._hops[ends[i]]["bloom"] = i
	for h: Array in hops:
		n._last = maxf(n._last, PlumForms.HOP * (float(h[2]) + 1.0))
	return n


## 첫 줄기가 떠나는 꽃: 그 적에게 가장 가까운 꽃 (ROOT_NEAR 밖). 순수 계산.
static func root_of(to: Vector2, center: Vector2, roots: PackedVector2Array) -> Vector2:
	var best := center
	var near := INF
	for r in roots:
		var d := r.distance_to(to)
		if d >= ROOT_NEAR and d < near:
			near = d
			best = r
	return best


## 마지막 타의 때 (이 그림이 난 뒤 초).
func last_hit() -> float:
	return _last


## 꽃이 필 자리 (순수, 시험): 더 뻗지 않는 가지 끝 가운데 서로 가장 먼 셋까지.
static func tips(hops: Array) -> PackedInt32Array:
	var left := range(hops.size()).filter(func(i: int) -> bool: return hops.all(func(h: Array) -> bool: return int(h[3]) != i))
	var at := func(i: int) -> Vector2: return (MetaRef.valid(hops[i][1]) as Enemy).global_position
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
	for c: Node2D in [n._bark, n._low]:  # 먹이 먼저, 꽃잎이 그 위 (둘 다 적 아래)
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
		if _t < PlumForms.HOP * (float(h["hop"]) + 1.0):  # 닿기 바로 앞 틀까지: 이 한 타에 쓰러진 적에게서는 터진다
			h["live"] = en != null and en.health.is_alive() and not EnemyLeap.is_hidden(en)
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
	return PlumForms.RAIN[-1] + DRY + 0.15 if spot else _last + maxf(0.05 + LEAP_DRY, REST)  # 길에 남은 꽃잎이 다 걷힐 때까지


func _dry() -> float:
	return clampf((_t - life() + DRY) / DRY if spot else (_t - _last - 0.05) / LEAP_DRY, 0.0, 1.0)


func _paint_bark() -> void:
	if spot == null:
		return
	var b := SaBrushBatch.new()
	b.splat(Vector2(0.0, spot.half * 0.45), Vector2(330.0, 210.0), 0.4, _t - PlumForms.RAIN[-1] + 0.02, Color(SaBrushBatch.INK, 0.9))
	b.flush(_bark, SaBrushBatch.SPLAT)


func _paint_low() -> void:
	if spot:
		_under.flush(_low, SaPlumBrush.PETAL)
		return
	var b := SaBrushBatch.new()
	for h in _hops:
		_left(b, h)
	for h in _hops:
		if int(h["bloom"]) >= 0:
			_bloom(b, h, _t - PlumForms.HOP * (float(h["hop"]) + 1.0) + OPEN)
	b.flush(_low, SaPlumBrush.PETAL)


## 튀는 줄기가 간 몫 k의 자리: 머리 위로 휘어 난다.
static func _leap_at(h: Dictionary, k: float) -> Vector2:
	var from: Vector2 = h["from"]
	var to: Vector2 = h["at"]
	return from.lerp(to, k) - Vector2(0.0, minf(from.distance_to(to) * ARC, ARC_MAX) * sin(PI * k))


## 길의 k에서 가는 쪽의 각.
static func _leap_way(h: Dictionary, k: float) -> float:
	return (_leap_at(h, minf(k + 0.04, 1.0)) - _leap_at(h, maxf(k - 0.04, 0.0))).angle()


## 튀는 꽃잎 한 줄기: 앞 꽃잎이 닿는 순간이 맞는 순간이고, 뒤따르는 꽃잎이 작아지며 이어진다. 닿으면 가던 쪽으로 터진다.
func _stream(b: SaBrushBatch, h: Dictionary) -> void:
	var now := (_t - PlumForms.HOP * float(h["hop"])) / PlumForms.HOP
	if now <= 0.0:
		return
	for j in range(STREAM - 1, -1, -1):  # 꼬리부터, 맨 앞 꽃잎이 위
		var k := now - STREAM_GAP * j
		if k > 0.0 and k <= 1.0:
			var size := STREAM_SIZE * HEAD * (1.0 - 0.72 * j / (STREAM - 1.0))
			var way := _leap_way(h, k)
			var loose := sin(float(h["turn"]) + j * 2.3) * j / (STREAM - 1.0)  # 뒤 꽃잎일수록 옆으로 흩날린다 (꼰 줄처럼 보이지 않게)
			b.piece(_leap_at(h, k) + Vector2.from_angle(way).orthogonal() * 22.0 * loose, Vector2(1.1, 0.66) * size, way - NOSE + 0.7 * loose, Color(PINK if j % 2 == 0 else PALE, 1.0 - 0.1 * j))
	var puff := (now - 1.0) * PlumForms.HOP / PUFF_SECS
	if puff <= 0.0 or puff >= 1.0 or not h["live"]:  # 닿기 전에 쓰러진 적의 빈자리에서는 안 터진다
		return
	var go := ((h["at"] as Vector2) - (h["from"] as Vector2)).angle()  # 휜 길의 끝은 늘 아래를 보니 간 쪽으로
	for i in PUFF:
		var way := go + PUFF_FAN * (float(i) / (PUFF - 1) - 0.5)
		var mid := 1.0 - absf(float(i) / (PUFF - 1) - 0.5)  # 가운데가 가장 크고 멀리
		b.piece((h["at"] as Vector2) + Vector2.from_angle(way) * PUFF_FAR * mid * StrokeReveal.ease_out(puff), Vector2(1.1, 0.72) * STREAM_SIZE * lerpf(1.4, 0.75, puff) * mid, way - NOSE,
			Color(PALE if i % 2 == 0 else PINK, 1.0 - puff * puff))


## 지나간 길에 내려앉는 꽃잎 (적 아래 층): 가던 쪽을 보고 눕는다.
func _left(b: SaBrushBatch, h: Dictionary) -> void:
	var age := _t - PlumForms.HOP * float(h["hop"])
	var gone := clampf((age - PlumForms.HOP) / REST, 0.0, 1.0)
	if gone >= 1.0:
		return
	for i in LEFT:
		var u := (i + 0.6) / LEFT
		var on := age - PlumForms.HOP * u
		if on > 0.0:
			var fall := clampf(on / 0.25, 0.0, 1.0)
			b.piece(_leap_at(h, u).lerp((h["from"] as Vector2).lerp(h["at"], u), fall), Vector2(1.0, 0.62) * STREAM_SIZE * lerpf(0.5, 0.85, u),
				_leap_way(h, u) - NOSE + sin(float(h["turn"]) + i * 2.4) * 0.35 * fall, Color(PINK if i % 2 == 0 else PALE, 0.9 * (1.0 - gone * gone)))


## 꽃 하나: 맞는 순간에 활짝. 크기·납작함·기울기는 BLOOMS대로 저마다.
func _bloom(b: SaBrushBatch, h: Dictionary, age: float) -> void:
	var look := BLOOMS[int(h["bloom"])]
	SaPlumBrush.bloom(b, h["at"], FLOWER * look.x, h["turn"], look.y, clampf(age / OPEN, 0.0, 1.0), _dry(), 1.0, look.z)



## 머리 위 덩이의 가운데 (적 몸 크기대로, 화면 위로 넘지 않게).
func ball_at() -> Vector2:
	var view := CameraView.rect(get_viewport())
	return Vector2(0.0, ball_y(spot.half, view.position.y - global_position.y if view.has_area() else -INF))


## 덩이의 높이: 머리 위(over_head), 화면 위 끝(top, 적 발에서)에 걸리면 몸 높이까지만 내려온다. 순수 계산.
static func ball_y(half: float, top: float = -INF) -> float:
	var y := over_head(half)
	return clampf(top + VIEW_TOP, y, maxf(y, -1.6 * half))


static func over_head(half: float) -> float:
	return -3.4 * (half - PlumForms.ROOM) - 60.0


## 꽃잎(차례 late 0~1)이 덩이를 떠나는 때: 가늘게 비롯해 굵어진다. 순수 계산.
static func leave_at(late: float) -> float:
	return PlumForms.POUR + (PlumForms.RAIN[-1] - PlumForms.POUR - DROP) * sqrt(late)


## 바닥에 닿는 때: 거의 한꺼번에, 마지막이 맞는 순간. 순수 계산.
static func land_at(late: float) -> float:
	return PlumForms.RAIN[-1] - LAND * (1.0 - late)


## 꽃비의 꽃잎들: 빨려 올라 돌고 → 기둥으로 쏟아지고 → 바닥을 따라 튄다. 적 아래 층(_under)과 위 층(_over)의 몫을 한 번에 셈한다.
func _pour() -> void:
	_under = SaBrushBatch.new()
	_over = SaBrushBatch.new()
	var top := ball_at()
	var hit := PlumForms.RAIN[-1]
	var feet := Vector2(0.0, spot.half * 0.45)
	var head := over_head(spot.half) * 0.75  # 이보다 높아야 몸 위 층
	for i in _drops.size():
		var d := _drops[i]
		var leave := leave_at(d["late"])
		var drop := land_at(d["late"]) - leave
		var turn: float = d["turn"]
		var size: float = d["size"]
		var at: Vector2
		var a := 1.0
		var over := false
		var long := 1.0
		var ball := top + (d["ball"] as Vector2).rotated(_t * 13.0) * Vector2(BALL, BALL * 0.8)
		if _t < leave:  # 저마다 휘어 올라가 덩이로 돈다
			var k := clampf((_t - GATHER * float(d["late"])) / RISE, 0.0, 1.0)
			at = SaBrushBatch.along(SaBrushBatch.arc(d["from"], ball, 0.3, 8), k * k)
			turn += _t * 9.0
			over = k > 0.85 and top.y <= head
		elif _t < leave + drop:
			var k := (_t - leave) / drop
			var off := smoothstep(0.0, 0.35, k)  # 덩이 속 자리에서 기둥으로 이어진다
			at = ball.lerp(top.lerp(feet, pow(k, 1.5)) + Vector2(float(d["side"]) * COLUMN * lerpf(MOUTH, 1.0, sqrt(k)), 0.0), off)
			turn += _t * 9.0
			if float(d["late"]) < 0.3:  # 앞선 꽃잎은 떨어지는 쪽으로 살짝 흐른다
				long = lerpf(1.0, 1.7, off)
				turn = lerp_angle(turn, PI * 0.5 - NOSE, off)
				a = lerpf(1.0, 0.7, off)
			over = at.y < head or (_t >= hit - 0.1 and i % 2 == 0)  # 몸 앞을 지나는 것은 닿기 전 0.1초, 절반만: 나머지는 몸 뒤로 흘러 적이 묻히지 않는다
		else:
			var k := clampf((_t - leave - drop) / 0.36, 0.0, 1.0)
			at = feet + (d["far"] as Vector2) * Vector2(SPLASH, SPLASH * 0.55) * (1.0 - pow(1.0 - k, 4.0)) - Vector2(0.0, 20.0 * sin(k * PI))
			turn = (d["far"] as Vector2).angle() - NOSE + sin(turn) * 0.8 * k  # 넓은 잎이 앞서 퍼지고, 가며 흐트러진다
			size *= 1.15
			a = 1.0 - _dry()
		(_over if over else _under).piece(at, Vector2(long, 0.85) * size, turn, Color(PINK if i % 3 != 0 else PALE, a))


func _draw() -> void:
	if spot == null:
		_over = SaBrushBatch.new()
		for h in _hops:
			_stream(_over, h)
	_over.flush(self, SaPlumBrush.PETAL)
