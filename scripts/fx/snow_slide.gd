class_name SnowSlide
extends Node2D
## 갈다합 필살을 못 풀었을 때의 눈사태 (30, SnowSlideData): 굳는 순간 살 곳 반대편에서 밀려와, 칠 때 앞 끝이 살 곳 줄에 닿는다 (앞 끝 = 맞는 끝).
## 큰 눈덩이 넷이 앞에서 구르고 뒤로 가루가 피어오른다 → 칠 때 한 번 하얗게 부딪혀 부서지고 → 지나간 자리는 꼬리부터 쓸려 없어진다.
## PilsalShapeFx가 만들고 거둔다 (굳음 creep · 침 play · 접힘 drop). 몸 아래에 그린다. 판정·때는 건드리지 않는다. 시뮬(GameTime.clock)에는 없음.
## 그리기 둘 (눈의 몸 하나, 덩이·가루·그늘 하나). 난수는 VfxRng.

const WIDE := 1700.0
const SPAN := 860.0  # 눈덩이가 늘어서는 폭 (화면 폭보다 조금 넓게)
const SMASH := 0.34  # 친 뒤 큰 눈덩이가 부서져 없어지는 초
const FLASH := 0.13

var d: SnowSlideData
var center := Vector2.ZERO
var dir := Vector2.DOWN
var exit := 280.0
var _e: WeakRef
var _t := 0.0
var _hit_at := 0.8
var _front := -INF
var _after := -1.0  # 친 뒤 초
var _emit := 0.0
var _balls := SnowBalls.new()
var _mass: Node2D
var _big: Array[Vector4] = []  # 옆 자리, 뒤처짐, 반지름, 씨
var _small: Array[Vector4] = []


static func make(e: Enemy, slide: SnowSlideData, to_strike: float) -> SnowSlide:
	if e == null or slide == null or GameTime.clock.is_valid() or not PilsalRange.active(e) or e.get_parent() == null:
		return null
	var v := SnowSlide.new()
	v._e = weakref(e)
	v.setup(slide, e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), to_strike)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위
	v.global_position = Vector2.ZERO
	return v


func setup(slide: SnowSlideData, c: Vector2, way: Vector2, out: float, to_strike: float) -> void:
	d = slide
	center = c
	dir = way.normalized()
	exit = out
	_hit_at = maxf(to_strike, 0.01)
	_front = front_at(d, exit, 0.0)
	material = d.material(SnowBalls.SHADER)
	(material as ShaderMaterial).set_shader_parameter("way", dir)
	_mass = Node2D.new()
	_mass.show_behind_parent = true
	_mass.material = d.material(SnowBalls.MASS)
	_mass.draw.connect(_draw_mass)
	_mass.rotation = dir.angle() - PI * 0.5
	var lit := Vector2(-0.4, -0.7).rotated(-_mass.rotation)
	(_mass.material as ShaderMaterial).set_shader_parameter("light", Vector3(lit.x, -lit.y, 0.59))
	add_child(_mass)
	for i in d.boulders:
		_big.append(Vector4(slot(i, d.boulders), VfxRng.range_f(0.0, 46.0), VfxRng.range_f(d.boulder_px.x, d.boulder_px.y), VfxRng.f()))
	for i in d.clods:
		_small.append(Vector4(slot(i, d.clods), VfxRng.range_f(-34.0, 60.0), VfxRng.range_f(d.clod_px.x, d.clod_px.y), VfxRng.f()))
	_show()


## i번째 덩이의 옆 자리 px (칸 안에서 조금씩 어긋남).
static func slot(i: int, n: int) -> float:
	return ((i + VfxRng.range_f(0.28, 0.72)) / maxf(n, 1.0) - 0.5) * SPAN


## 앞 끝의 자리 (순수): 가운데에서 살 곳 쪽으로 px. k = 치는 때까지 간 몫 (1 = 친다 = 살 곳 줄).
static func front_at(s: SnowSlideData, out: float, k: float) -> float:
	return lerpf(-s.start_px, out - s.lip_px, pow(clampf(k, 0.0, 1.0), s.ease_in))


## 눈이 화면을 덮어 온 몫 0~1: 붉은 바탕(PilsalRangeView)이 흰 눈을 분홍으로 물들이지 않게 그만큼 물러난다.
func cover() -> float:
	return smoothstep(0.4, 0.75, _t / _hit_at)


## 친 뒤 몸이 남은 길이 px (순수): 꼬리가 앞 끝까지 쓸려 온다.
static func depth_after(s: SnowSlideData, after: float) -> float:
	return s.depth_px * (1.0 - smoothstep(0.07, 0.07 + s.tail_sec, after))


## 친다: 앞 끝이 줄에 닿고, 큰 눈덩이가 부서져 가루가 솟는다.
func strike() -> void:
	if _after >= 0.0:
		return
	_after = 0.0
	_front = front_at(d, exit, 1.0)
	var over := dir.orthogonal()
	for b in _big:
		var at := _spot(b, b.z)
		for i in 5:
			_balls.toss(SnowBalls.Kind.BALL, at + over * VfxRng.range_f(-0.6, 0.6) * b.z, over * VfxRng.range_f(-210.0, 210.0) - dir * VfxRng.range_f(40.0, 170.0) + Vector2(0, -VfxRng.range_f(120.0, 330.0)),
				VfxRng.range_f(0.16, 0.36) * b.z, VfxRng.range_f(0.45, 0.75), 900.0, 0.6)
	for i in d.burst:
		_puff(slot(i, d.burst), VfxRng.range_f(0.0, 90.0), 1.35, 2.0)
	if Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.4)
	_show()


## 범위가 걷혔다: 치기 전이면 거둔다. 친 뒤에는 제 손으로 쓸려 없어진다.
func let_go() -> void:
	if _after < 0.0:
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	var e := _e.get_ref() as Enemy if _e else null
	if _after < 0.0 and (e == null or not PilsalRange.active(e)):  # 치기 전에 접혔다
		queue_free()
		return
	if _after >= 0.0:
		_after += delta
		if _after > SMASH + d.tail_sec and _balls.bits.is_empty():
			queue_free()
			return
	else:
		if e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.has_meta(BossPilsalAnswer.ATTACK_MUST):
			_hit_at = _t + e.attack.windup_left()  # 늦춰 치면 (지옥 반 박자) 눈도 그만큼 늦게
		_front = maxf(_front, front_at(d, exit, _t / maxf(_hit_at, 0.01)))
		_emit += delta * d.puffs
		while _emit >= 1.0:
			_emit -= 1.0
			_puff(VfxRng.range_f(-0.5, 0.5) * SPAN, VfxRng.range_f(30.0, 190.0), 1.0, 1.0)
	_balls.step(delta)
	_balls.fence(center, dir, exit - d.lip_px)
	_show()


## 가루 한 송이: 앞 끝 뒤에서 위로 피어올라 뒤로 처진다.
func _puff(side: float, back: float, size: float, push: float) -> void:
	var up := Vector2(0, -VfxRng.range_f(50.0, 130.0)) * push * maxf(-dir.dot(Vector2.UP), 0.25)
	_balls.toss(SnowBalls.Kind.PUFF, center + dir * (_front - back) - dir.orthogonal() * side, up - dir * VfxRng.range_f(20.0, 90.0) * push + dir.orthogonal() * VfxRng.range_f(-40.0, 40.0),
		VfxRng.range_f(d.puff_px.x, d.puff_px.y) * size, VfxRng.range_f(0.5, 0.85), 0.0, 1.6, 0.7)


## 덩이 b(반지름 r)의 가운데: 앞쪽 끝이 앞 끝을 넘지 않는다.
func _spot(b: Vector4, r: float) -> Vector2:
	return center + dir * (minf(_front - b.y, _front) - r) - dir.orthogonal() * b.x


func _show() -> void:
	_mass.position = center + dir * (_front - d.body_lag_px)
	var gone := _front + d.start_px
	var m := _mass.material as ShaderMaterial
	m.set_shader_parameter("scroll", gone * 0.3)
	m.set_shader_parameter("depth", depth_after(d, _after) if _after >= 0.0 else minf(d.depth_px, 170.0 + gone))
	m.set_shader_parameter("flash", _flash())
	m.set_shader_parameter("keep", 1.0 - smoothstep(0.3, 0.3 + d.tail_sec * 0.7, _after))
	queue_redraw()


func _flash() -> float:
	return clampf(1.0 - _after / FLASH, 0.0, 1.0) if _after >= 0.0 else 0.0


func _draw_mass() -> void:
	var h := d.depth_px + 90.0
	var pts := PackedVector2Array([Vector2(-WIDE * 0.5, -h), Vector2(WIDE * 0.5, -h), Vector2(WIDE * 0.5, 0), Vector2(-WIDE * 0.5, 0)])
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2(p.x, -p.y))
	RenderingServer.canvas_item_add_triangle_array(_mass.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), pts, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), uvs)


func _draw() -> void:
	var gone := _front + d.start_px
	var glow := _flash()
	var left := 1.0 - smoothstep(0.05, SMASH, _after)
	var up := maxf(dir.y, 0.0)  # 통통 튀는 것은 화면 위로: 살 곳이 위면 줄을 넘으니 튀지 않는다
	_balls.add_bits(SnowBalls.Kind.PUFF, glow)
	for b in _big:
		var r := b.z * lerpf(0.72, 1.0, clampf(gone / d.start_px, 0.0, 1.0)) * left  # 굴러오며 커진다
		var at := _spot(b, r)
		var hop := absf(sin(gone / (r * 2.2 + 1.0) + b.w * TAU)) * r * 0.16 * up if _after < 0.0 else 0.0
		_balls.add(SnowBalls.Kind.SHADE, at + Vector2(0, r * 0.15) - dir * r * 0.3, r * 1.12, 0.0, b.w, 0.0, 1.0)
		_balls.add(SnowBalls.Kind.BALL, at + Vector2(0, -hop), r, gone / (TAU * b.z), b.w, glow)
	for b in _small:
		var r := b.z * left
		_balls.add(SnowBalls.Kind.BALL, _spot(b, r) + Vector2(0, -absf(sin(gone / (r * 3.0 + 1.0) + b.w * TAU)) * r * 0.7 * up), r, gone / (TAU * b.z), b.w, glow)
	_balls.add_bits(SnowBalls.Kind.BALL, glow)
	_balls.flush(self)
