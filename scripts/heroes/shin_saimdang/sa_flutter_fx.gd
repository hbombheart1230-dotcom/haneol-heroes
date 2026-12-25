class_name SaFlutterFx
extends Node2D
## 풀벌레 변형 그림 (32).
## 번지는 나비(spread): 물린 적에게서 나비들이 옆 적들로 부채처럼 날아가고, 앉은 적에게서 또 다음 적들로 번진다.
## 한 놈 물기(prey): 흩어진 나비들이 보랏빛 먹 획을 끌고 한 적에게 휘감겨 들어와 한꺼번에 문다. 앉은 나비는 몸 가장자리에만 (몸을 안 덮는다).
## 획은 몸 아래 층 한 번, 나비는 위층 한 번. 그림만 — 무는 때는 on_land가 알린다.

const FLY := 0.3
const FLY_IN := 0.42
const STAY := 0.5
const DRY := 0.35

var on_land: Callable  ## (번호) 나비가 닿는 순간
var ways: Array[PackedVector2Array] = []
var starts := PackedFloat32Array()
var sizes := PackedFloat32Array()
var fly := FLY
var focus := false
var foe: Node2D
var _t := 0.0
var _landed := 0
var _low: Node2D
var _end := 0.0


## hops = [[떠나는 자리, 닿는 자리, 떠나는 때(초)], …] (세계 좌표).
static func spread(ctx: SkillContext, at: Vector2, hops: Array, size: float) -> SaFlutterFx:
	var n := _make(ctx, at)
	if n == null:
		return null
	for i in hops.size():
		var h: Array = hops[i]
		n._add(SaBrushBatch.arc((h[0] as Vector2) - at, (h[1] as Vector2) - at, 0.26 if i % 2 == 0 else -0.26), h[2], size * (1.0 if float(h[2]) <= 0.01 else 0.8))
	n._ready_fx()
	return n


static func prey(ctx: SkillContext, p_foe: Node2D, half: float, count: int, size: float) -> SaFlutterFx:
	var n := _make(ctx, p_foe.global_position)
	if n == null:
		return null
	n.foe = p_foe
	n.focus = true
	n.fly = FLY_IN
	for i in count:
		var a := TAU * i / count - PI * 0.5
		var way := PackedVector2Array()
		for k in 17:  # 바깥에서 돌며 조여 드는 길
			var u := k / 16.0
			way.append(Vector2.from_angle(a - 2.1 * (1.0 - u)) * Vector2(1.0, 0.8) * lerpf(230.0, half + size * 0.28, 1.0 - pow(1.0 - u, 1.6)) + Vector2(0, -half * 0.8 * u))
		n._add(way, 0.035 * (i % 3), size)
	n._ready_fx()
	return n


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
	while _landed < ways.size() and _t >= starts[_landed] + fly:
		if on_land.is_valid():
			on_land.call(_landed)
		_landed += 1
	if _t >= _end + STAY + DRY:
		queue_free()
		return
	queue_redraw()
	_low.queue_redraw()


func _fade() -> float:
	return clampf((_end + STAY + DRY - _t) / DRY, 0.0, 1.0)


## 나비가 끌고 온 먹 획: 떠난 자리부터 마른다.
func _draw_low() -> void:
	var b := SaBrushBatch.new()
	for pass_i in 2:
		for i in ways.size():
			var k := clampf((_t - starts[i]) / fly, 0.0, 1.0)
			if k <= 0.0:
				continue
			var head := 1.0 - pow(1.0 - k, 1.7)
			var tail := clampf((_t - starts[i] - fly * 0.6) / 0.45, 0.0, 1.0)
			var w := sizes[i] * (0.62 if pass_i == 0 else 0.34)
			b.ribbon(ways[i], w, Color(SaBrushBatch.INK if pass_i == 0 else SaBrushBatch.VIOLET, (1.0 - tail * 0.6)), tail * 0.96, head, true)
	b.flush(_low, SaBrushBatch.LINE)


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
		if focus and k >= 1.0:  # 앉으면 머리가 몸 쪽
			turn = (-at + Vector2(0, -at.length() * 0.1)).angle() + PI * 0.5
		b.piece(at + (Vector2.ZERO if focus else Vector2(0, -26.0 * k)), Vector2(flap, 1.0) * sizes[i] * bite * (1.0 if k >= 1.0 else 0.8 + 0.2 * k), turn, Color(1, 1, 1, _fade()))
	b.flush(self, SaBrushBatch.WING)
