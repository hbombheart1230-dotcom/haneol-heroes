class_name SaFlutterFx
extends Node2D
## 풀벌레 변형 그림 (32).
## 한 놈 물기(prey): 나비들이 좌우 두 줄기로 갈라져 한 적을 집게처럼 에워싸며 문다. 두 차례의 물기가 끝날 때마다 먹 획 둘이 양옆에서 내리꽂혀 다리께에서 엇갈린다 (33, 뒤가 더 크다). 닿은 뒤에는 다리 둘레를 넓게 돌다가
## 무는 순간에만 번갈아 다리께에 닿았다 떨어진다 (얼굴·가슴·예고를 안 덮는다).
## 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 무는 피해는 CritterForms가 같은 때에.

const FLY_IN := 0.42
const CIRCLE := 1.0   ## 한 놈 물기: 닿은 뒤 도는 초
const SPIN := 1.5     ## 도는 빠르기 (rad/초)
const BITE := 0.6     ## 한 마리가 다시 무는 간격(초)
const SLIDE := 0.22   ## 떨쳐진 뒤 곁의 적으로 옮겨 앉는 초
const DRY := 0.35
const STAGGER := 0.045  ## 나비가 떠나는 사이 (CritterForms의 무는 때와 같게)
const BOW := 0.3        ## 두 줄기가 옆으로 벌어지는 몫 (거리에서)
const SNAP := 0.07      ## 두 획이 다물리는 초
const JAW := 0.34       ## 다문 획이 보이는 초

var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var fly := FLY_IN
var foe: Node2D
var _t := 0.0
var _off := -1.0  ## 떨쳐 낸 때: 그 뒤로는 사방으로 흩어지며 사라진다
var _low: Node2D
var _end := 0.0
var _ring := Vector2.ZERO  ## 도는 타원 (반지름 둘)
var _seats := PackedFloat32Array()
var _from := Vector2.ZERO
var _moved := -1.0
var _was := Vector2.ZERO    ## 옮겨 앉기 전의 _ring
var _bit: Array[int] = [0, 0]  ## 다무는 획마다: 0 아직, 1 다묾, -1 물 적이 없어 건너뜀


static func prey(ctx: SkillContext, p_foe: Node2D, half: float, count: int, size: float) -> SaFlutterFx:
	var n := _make(ctx, p_foe.global_position)
	if n == null:
		return null
	n.foe = p_foe
	n._ring = _ring_of(half, size)
	var from := ctx.player.global_position - p_foe.global_position
	var wide := from.orthogonal().normalized()
	for i in count:  # 짝수는 오른쪽, 홀수는 왼쪽 줄기로: 앉는 자리는 그쪽 반 바퀴에 고르게
		n._seats.append(from.angle() + (0.5 + i / 2) * TAU / count * (1.0 if i % 2 == 0 else -1.0))
		var seat := n._orbit(i, 0.0)
		var side := -1.0 if i % 2 == 0 else 1.0  # 앉을 쪽으로 벌어진다 (orthogonal은 각이 줄어드는 쪽)
		var lane := 1.0 + 0.12 * (i / 2)  # 같은 줄기 안에서는 조금씩 비켜서
		var way := PackedVector2Array()
		for k in 17:
			var u := k / 16.0
			way.append(from.lerp(seat, u) + wide * side * sin(pow(u, 1.3) * PI) * maxf(from.length() * BOW, half * 1.1) * lane)
		n._add(way, STAGGER * i, size)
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
	return CIRCLE


static func _ring_of(half: float, size: float) -> Vector2:
	return Vector2(half * 1.35 + size * 0.3, half * 0.62)


## 떨쳐진 물결이 곁의 적 둘레로 옮겨 앉는다.
func move_to(p_foe: Node2D, half: float) -> void:
	_from = global_position
	_moved = _t
	_was = _ring
	foe = p_foe
	_ring = _ring_of(half, sizes[0])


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
		global_position = foe.global_position if _moved < 0.0 else _from.lerp(foe.global_position, smoothstep(0.0, SLIDE, _t - _moved))
	if _t >= _end + _stay() + DRY:
		queue_free()
		return
	queue_redraw()
	_low.queue_redraw()


func _fade() -> float:
	return clampf((_end + _stay() + DRY - _t) / DRY, 0.0, 1.0)


## 나비가 끌고 온 먹 획: 줄기마다 하나 (맨 앞 나비의 길), 떠난 자리부터 마른다.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for i in mini(ways.size(), 2):
		var k := clampf((_t - starts[i]) / fly, 0.0, 1.0)
		var tail := clampf((_t - starts[i] - fly * 0.55) / 0.45, 0.0, 1.0)
		SaThreadFx.hairs(b, ways[i], sizes[i] * 0.72, func(u: float) -> float: return 0.35 + 0.65 * sin(PI * pow(u, 0.8)), tail * 0.96, 1.0 - pow(1.0 - k, 1.7), 1.0 - tail * tail)
	b.flush(_low, SaBrushBatch.LINE)


## 물 적이 아직 서 있나.
func _alive() -> bool:
	if not is_instance_valid(foe) or foe.is_queued_for_deletion():
		return false
	var e := MetaRef.valid(foe) as Enemy
	return e == null or e.health.is_alive()


## n번째 물기의 마지막 입이 닿는 때 (이 노드가 생긴 뒤 초).
func snap_at(n: int) -> float:
	return starts[-1] + fly + BITE * n


## 다무는 획 둘 (벌레의 턱): 양옆 바깥에서 휘어 내려와 age 0 (마지막 입)에 다리께에서 엇갈린다. 떨쳐졌으면 없다.
func _jaw(b: SaBrushBatch, age: float, big: float) -> void:
	if age < -SNAP or age >= JAW or (_off >= 0.0 and _off < _t - age):
		return
	var k := clampf((age + SNAP) / SNAP, 0.0, 1.0)
	var old := clampf(age / JAW, 0.0, 1.0)
	var left := _moved >= 0.0 and _t - age - SNAP < _moved  # 옮겨 앉기 전에 다문 획은 물었던 그 적의 자리에 남는다
	var r := (_was if left else _ring) * big
	var spot := _from - global_position if left else Vector2.ZERO
	if not left and _moved >= 0.0 and is_instance_valid(foe):  # 옮겨 앉는 동안 새로 다무는 획은 새 적의 자리에
		spot = foe.global_position - global_position
	for side: float in [-1.0, 1.0]:
		var out := spot + Vector2(side * r.x * 0.45 * (1.0 - k * k), 0.0)
		var hook := SaBrushBatch.arc(Vector2(side * r.x * 1.05, -r.y * 2.1) + out, Vector2(-side * r.x * 0.32, r.y * 0.75) + out, side * 0.34, 14)
		SaThreadFx.hairs(b, hook, r.x * 0.4, func(u: float) -> float: return smoothstep(0.0, 0.2, u + 0.12) * (1.0 - 0.55 * u), clampf(old * 1.5 - 0.6, 0.0, 0.85), maxf(k, 0.12), 1.0 - old * old)


func _draw() -> void:
	var b := SaBrushBatch.new()
	for n in 2:
		if _bit[n] == 0 and _t >= snap_at(n) - SNAP:
			_bit[n] = 1 if _alive() else -1
		if _bit[n] > 0:
			_jaw(b, _t - snap_at(n), 1.0 if n == 0 else 1.25)
	b.flush(self, SaBrushBatch.LINE)
	b = SaBrushBatch.new()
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
		if k >= 1.0:  # 닿은 뒤: 도는 쪽을 보고 돈다
			at = _orbit(i, s - fly)
			turn = (_orbit(i, s - fly + 0.05) - at).angle() + PI * 0.5
		if _off >= 0.0:
			var out := at.normalized() if at.length() > 1.0 else Vector2.from_angle(_seats[i])
			at += out * 150.0 * sqrt(clampf((_t - _off) / DRY, 0.0, 1.0))
			turn = out.angle() + PI * 0.5
		b.piece(at, Vector2(flap, 1.0) * sizes[i] * bite * (1.0 if k >= 1.0 else 0.8 + 0.2 * k), turn, Color(1, 1, 1, _fade()))
	b.flush(self, SaBrushBatch.WING)
