class_name SaFlutterFx
extends Node2D
## 풀벌레 변형 그림 (32).
## 번지는 나비(spread): 물린 적에게서 나비들이 옆 적들로 부채처럼 날아가고, 앉은 적에게서 또 다음 적들로 번진다.
## 한 놈 물기(prey): 나비들이 줄지어 한 물결로 굽이쳐 한 적에게만 쏟아져 들어가 문다. 닿은 뒤에는 다리 둘레를 넓게 돌다가
## 무는 순간에만 번갈아 다리께에 닿았다 떨어진다 (얼굴·가슴·예고를 안 덮는다).
## 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 무는 피해는 CritterForms가 같은 때에.

const FLY := 0.3
const NEAR := 190.0   ## 첫 나비가 고르는 가장 가까운 거리
const APART := 0.42    ## 첫 나비 길 사이 각 (라디안)
const FLY_IN := 0.42
const STAY := 0.5
const CIRCLE := 1.0   ## 한 놈 물기: 닿은 뒤 도는 초
const SPIN := 1.5     ## 도는 빠르기 (rad/초)
const BITE := 0.6     ## 한 마리가 다시 무는 간격(초)
const TRAIL := 0.5    ## 번지는 나비가 끄는 먹 길의 진하기
const TRAIL_DRY := 0.2
const DRY := 0.35

var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var fly := FLY
var focus := false
var foe: Node2D
var _t := 0.0
var _off := -1.0  ## 떨쳐 낸 때: 그 뒤로는 사방으로 흩어지며 사라진다
var _low: Node2D
var _end := 0.0
var _ring := Vector2.ZERO  ## 도는 타원 (반지름 둘)
var _seats := PackedFloat32Array()


## hops = [[떠나는 자리, 닿는 자리, 떠나는 때(초)], …] (세계 좌표).
static func spread(ctx: SkillContext, at: Vector2, hops: Array, size: float) -> SaFlutterFx:
	var n := _make(ctx, at)
	if n == null:
		return null
	for i in hops.size():
		var h: Array = hops[i]
		n._add(SaBrushBatch.arc((h[0] as Vector2) - at, (h[1] as Vector2) - at, 0.26 if i % 2 == 0 else -0.26), h[2], size * (1.0 if float(h[2]) <= 0.01 else 0.75))
	n._ready_fx()
	return n


## 번질 길 고르기: from에서 가까운 first명, 그다음 앉은 적마다 아직 안 간 적 가운데 바깥쪽으로 가장 가까운 하나 (길이 안 엉키게).
static func hops_of(from: Node2D, foes: Array, first: int, jump: float) -> Array:
	var c := from.global_position
	var left := foes.filter(func(e: Node2D) -> bool: return e != from and is_instance_valid(e))
	left.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(c) < y.global_position.distance_squared_to(c))
	var hops: Array = []
	var seats: Array = []
	for near: float in [NEAR, NEAR * 0.5, 0.0]:  # 먼저 조금 떨어진 적에게 (날아가는 것이 보이게), 모자라면 바로 옆도
		for e: Node2D in left.duplicate():
			var way := e.global_position - c
			if hops.size() >= first or way.length() > jump or way.length() < near:
				continue
			if seats.any(func(o: Node2D) -> bool: return absf(way.angle_to(o.global_position - c)) < APART):
				continue  # 방향이 겹치지 않게: 부채로 퍼진다
			hops.append([c, e.global_position, 0.0, e])
			seats.append(e)
			left.erase(e)
	for seat: Node2D in seats:
		var p := seat.global_position
		var best: Node2D = null
		for e: Node2D in left:
			var way := e.global_position - p
			if way.length() <= jump and way.dot(p - c) > 0.0 and (best == null or way.length() < best.global_position.distance_to(p)):
				best = e
		if best:
			left.erase(best)
			hops.append([p, best.global_position, FLY + 0.06 + 0.02 * hops.size(), best])
	return hops


static func prey(ctx: SkillContext, p_foe: Node2D, half: float, count: int, size: float) -> SaFlutterFx:
	var n := _make(ctx, p_foe.global_position)
	if n == null:
		return null
	n.foe = p_foe
	n.focus = true
	n.fly = FLY_IN
	n._ring = Vector2(half * 1.35 + size * 0.3, half * 0.62)
	var from := ctx.player.global_position - p_foe.global_position
	var wide := from.orthogonal().normalized()
	for i in count:  # 모두 같은 물결을 타고 (조금씩 비켜) 한 적에게: 앉는 자리만 몸 가장자리에 고르게
		n._seats.append(from.angle() + (i - (count - 1) * 0.5) * TAU / count)
		var seat := n._orbit(i, 0.0)
		var off := wide * (16.0 * (i % 3 - 1))
		var way := PackedVector2Array()
		for k in 17:
			var u := k / 16.0
			var p := from.lerp(seat, u) + off * (1.0 - u) + wide * sin(u * TAU * 0.9) * from.length() * 0.24 * (1.0 - u * 0.6)
			way.append(p)
		n._add(way, 0.045 * i, size)
	n._ready_fx()
	return n


## 대장급이 떨쳐 냄: 있던 자리에서 바깥으로 흩어진다.
func scatter() -> void:
	if _off < 0.0:
		_off = _t
		_end = minf(_end, _t - _stay())


## 닿은 뒤 s초의 자리: 다리 둘레 타원을 돌고, 무는 순간 (닿을 때와 그 뒤 BITE초마다) 안으로 들어갔다 나온다.
func _orbit(i: int, s: float) -> Vector2:
	var next := fposmod(s, BITE)
	var near := maxf(1.0 - minf(next, BITE - next) / 0.13, 0.0)
	return Vector2.from_angle(_seats[i] + SPIN * s) * _ring * (1.0 - 0.42 * near) + Vector2(0, -_ring.y * 0.3)


func _stay() -> float:
	return CIRCLE if focus else STAY


static func _make(ctx: SkillContext, at: Vector2) -> SaFlutterFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaFlutterFx.new()
	ctx.add_to_world(n, at)
	n.z_index = 6
	return n


func _add(way: PackedVector2Array, start: float, size: float) -> void:
	ways.append(way)
	starts.append(start)
	sizes.append(size)
	_end = maxf(_end, start + fly)


func _ready_fx() -> void:
	_low = Node2D.new()
	add_child(_low)
	SaBrushBatch.under(_low)
	_low.draw.connect(_draw_low)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(foe):
		global_position = foe.global_position
	if _t >= _end + _stay() + DRY:
		queue_free()
		return
	queue_redraw()
	_low.queue_redraw()


func _fade() -> float:
	return clampf((_end + _stay() + DRY - _t) / DRY, 0.0, 1.0)


## 나비가 끌고 온 먹 획: 떠난 자리부터 마른다.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for pass_i in 2:
		for i in ways.size():
			var k := clampf((_t - starts[i]) / fly, 0.0, 1.0)
			if k <= 0.0:
				continue
			var head := 1.0 - pow(1.0 - k, 1.7)
			var tail := clampf((_t - starts[i] - fly * 0.6) / 0.75, 0.0, 1.0)
			var a := 1.0 - tail * 0.6
			if not focus:  # 졸병 발치를 오래 덮지 않게: 옅게 긋고 닿자마자 마른다
				tail = clampf((_t - starts[i] - fly * 0.75) / TRAIL_DRY, 0.0, 1.0)
				a = TRAIL * (1.0 - tail)
			var w := sizes[i] * (0.95 if pass_i == 0 else 0.55)
			b.ribbon(ways[i], w, Color(SaBrushBatch.INK if pass_i == 0 else SaBrushBatch.VIOLET, a * (1.0 if pass_i == 0 else 0.85)), tail * 0.96, head, true)
	b.flush(_low, SaBrushBatch.STROKE)


func _draw() -> void:
	var b := SaBrushBatch.new()
	for i in ways.size():
		var s := _t - starts[i]
		if s < 0.0:
			continue
		var k := clampf(s / fly, 0.0, 1.0)
		var head := 1.0 - pow(1.0 - k, 1.7)
		var at := SaBrushBatch.along(ways[i], head)
		var go := SaBrushBatch.along(ways[i], head + 0.02) - SaBrushBatch.along(ways[i], maxf(head - 0.02, 0.0))
		var turn := go.angle() + PI * 0.5
		var flap := 0.45 + 0.55 * absf(sin(_t * 24.0 + i * 1.7))
		var bite := 1.0 + 0.3 * maxf(1.0 - absf(s - fly) / 0.1, 0.0)
		if focus and k >= 1.0:  # 닿은 뒤: 도는 쪽을 보고 돈다
			at = _orbit(i, s - fly)
			turn = (_orbit(i, s - fly + 0.05) - at).angle() + PI * 0.5
		if _off >= 0.0:
			var out := at.normalized() if at.length() > 1.0 else Vector2.from_angle(_seats[i])
			at += out * 150.0 * sqrt(clampf((_t - _off) / DRY, 0.0, 1.0))
			turn = out.angle() + PI * 0.5
		b.piece(at + (Vector2.ZERO if focus else Vector2(0, -26.0 * k)), Vector2(flap, 1.0) * sizes[i] * bite * (1.0 if k >= 1.0 else 0.8 + 0.2 * k), turn, Color(1, 1, 1, _fade()))
	b.flush(self, SaBrushBatch.WING)
