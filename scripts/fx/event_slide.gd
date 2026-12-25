class_name EventSlide
extends Node2D
## 4군 전장 눈사태의 구르는 덩이와 가루 (31): 눈 더미(event_snowfall)의 앞머리에서 큰 덩이 서넛과 잔 덩이가 구르고, 뒤로 가루가 핀다 → 칠 때 부서져 튄다.
## 덩이는 갈다합 필살과 같은 부품 (SnowBalls, 30), 푸른 테 없이. 옆과 아래는 맞는 띠를 넘지 않는다. 그리기 하나.

const HOP := 14.0

var d: EventArtData
var after := -1.0
var _half := Vector2.ZERO
var _front := 0.0  # 위 끝에서 내려온 px
var _emit := 0.0
var _balls := SnowBalls.new()
var _big: Array[Vector4] = []  # 옆 자리, 뒤처짐, 반지름, 씨


static func make(a: EventArtData, at: Vector2, half: Vector2) -> EventSlide:
	var v := EventSlide.new()
	v.d = a
	v._half = half
	v.position = at
	v.material = a.slide.material(SnowBalls.SHADER)
	var m := v.material as ShaderMaterial
	var body: Color = a.slide.palette.body
	m.set_shader_parameter("deep", body.lerp(Color(0.62, 0.68, 0.74), 0.5))  # 그늘은 옅은 잿빛
	m.set_shader_parameter("ink", body)  # 테 없음
	var n := a.big + a.small
	for i in n:
		var large := i < a.big
		var r := VfxRng.range_f(a.big_px.x, a.big_px.y) if large else lerpf(a.small_px.x, a.small_px.y, pow(VfxRng.f(), 2.0))
		var k := (i + VfxRng.range_f(0.15, 0.85)) / a.big if large else VfxRng.f()
		var side := (k - 0.5) * 2.0 * half.x
		v._big.append(Vector4(clampf(side, r - half.x, half.x - r), VfxRng.range_f(0.0, 34.0) if large else VfxRng.range_f(-6.0, 90.0), r, VfxRng.f()))
	v.visible = false
	return v


## 앞 끝이 내려온 몫 (순수): 치기 left초 전. 처음엔 천천히, 갈수록 빠르게.
static func fell(a: EventArtData, left: float) -> float:
	return pow(clampf(1.0 - left / maxf(a.fall_time, 0.01), 0.0, 1.0), 1.5)


func fall(left: float) -> void:
	_front = fell(d, left) * _half.y * 2.0
	visible = _front > 1.0


func strike() -> void:
	after = 0.0
	visible = true
	_front = _half.y * 2.0
	for b in _big:
		var at := _spot(b)
		for i in 5 if b.z >= d.big_px.x else 1:
			_balls.toss(SnowBalls.Kind.BALL, at, Vector2(VfxRng.range_f(-120.0, 120.0), -VfxRng.range_f(90.0, 240.0)), VfxRng.range_f(0.2, 0.4) * b.z, VfxRng.range_f(0.35, 0.55), 800.0, 0.6)
		_balls.toss(SnowBalls.Kind.PUFF, at, Vector2(VfxRng.range_f(-40.0, 40.0), -VfxRng.range_f(30.0, 90.0)), maxf(b.z, 22.0), VfxRng.range_f(0.4, 0.65), 0.0, 1.6, 0.6)


func _process(delta: float) -> void:
	if after >= 0.0:
		after += delta
	if not visible:
		return
	_balls.step(delta)
	for b in _balls.bits:  # 튄 조각도 맞는 띠 안에
		b.at.x = clampf(b.at.x, b.r - _half.x, _half.x - b.r)
		b.at.y = minf(b.at.y, _half.y - b.r)
	if after < 0.0:
		_emit += delta * d.powder
	while _emit >= 1.0:  # 앞머리 뒤로 피는 눈보라 가루
		_emit -= 1.0
		_balls.toss(SnowBalls.Kind.PUFF, Vector2(VfxRng.range_f(-0.92, 0.92) * _half.x, _front - _half.y - VfxRng.range_f(20.0, 70.0)),
			Vector2(VfxRng.range_f(-50.0, 50.0), -VfxRng.range_f(40.0, 120.0)), VfxRng.range_f(18.0, 40.0), VfxRng.range_f(0.4, 0.7), 0.0, 1.5, 0.8)
	queue_redraw()


## 눈덩이의 가운데: 앞 끝도 옆 끝도 넘지 않는다.
func _spot(b: Vector4) -> Vector2:
	return Vector2(b.x, maxf(_front - b.y - b.z, b.z * 0.5) - _half.y)


func _draw() -> void:
	var left := 1.0 - smoothstep(0.05, 0.3, after)
	_balls.add_bits(SnowBalls.Kind.PUFF)  # 가루는 덩이 뒤에
	for b in _big:
		var r := b.z * left * clampf(_front / 60.0, 0.3, 1.0)
		var at := _spot(b)
		var hop := absf(sin(_front / (b.z * 1.6) + b.w * TAU)) * HOP if after < 0.0 else 0.0
		_balls.add(SnowBalls.Kind.SHADE, at + Vector2(0, r * 0.3), r * 1.1, 0.0, b.w)
		_balls.add(SnowBalls.Kind.BALL, at - Vector2(0, hop), r, _front / (TAU * b.z), b.w)
	_balls.add_bits(SnowBalls.Kind.BALL)
	_balls.flush(self)
