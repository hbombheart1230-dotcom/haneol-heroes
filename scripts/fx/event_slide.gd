class_name EventSlide
extends Node2D
## 4군 전장 눈사태의 구르는 덩이와 가루 (31): 눈 더미(event_snowfall)의 크기가 크게 섞인 덩이들이 앞머리와 함께 굴러와 저마다의 자리에 쌓이고 뒤로 가루가 핀다 → 칠 때 조각이 튄다 → 위(꼬리)부터 없어진다.
## 덩이는 갈다합 필살과 같은 부품 (SnowBalls, 30), 푸른 테 없이. 옆과 아래는 맞는 띠를 넘지 않는다. 그리기 하나.

const HOP := 14.0

var d: EventArtData
var after := -1.0
var _half := Vector2.ZERO
var _front := 0.0  # 위 끝에서 내려온 px
var _emit := 0.0
var _balls := SnowBalls.new()
var _big: Array[Vector4] = []  # 옆 자리, 멈출 자리 (위 끝에서 px), 반지름, 씨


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
	for g: Array in [[a.big, a.big_px], [a.mid, a.mid_px], [a.small, a.small_px]]:
		var n: int = g[0]
		for i in n:
			var r := VfxRng.range_f((g[1] as Vector2).x, (g[1] as Vector2).y)
			var side := ((i + VfxRng.range_f(0.1, 0.9)) / n - 0.5) * 2.0 * half.x
			v._big.append(Vector4(clampf(side, r - half.x, half.x - r), VfxRng.range_f(r * 0.85, half.y * 2.0 - r), r, VfxRng.f()))
	v._big.sort_custom(func(p: Vector4, q: Vector4) -> bool: return p.y + p.z < q.y + q.z)  # 아래 것이 앞에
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
		if b.z < d.mid_px.x:
			continue
		for i in 3:
			_balls.toss(SnowBalls.Kind.BALL, at, Vector2(VfxRng.range_f(-120.0, 120.0), -VfxRng.range_f(90.0, 240.0)), minf(VfxRng.range_f(0.15, 0.35) * b.z, 13.0), VfxRng.range_f(0.35, 0.55), 800.0, 0.6)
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


## 눈덩이의 가운데: 앞머리를 따라 구르다 제자리에 멈춘다. 앞 끝도 옆 끝도 넘지 않는다.
func _spot(b: Vector4) -> Vector2:
	return Vector2(b.x, clampf(_front - b.z, 0.0, b.y) - _half.y)


## 걷히는 줄이 위 끝에서 내려온 px (순수): 덮여 있다가 위부터. 덩이는 이 줄이 지나면 작아져 없어진다.
static func tail_px(a: EventArtData, full: float, t: float) -> float:
	return full * 1.2 * smoothstep(0.0, a.clear_time, t - a.stay_time) if t >= 0.0 else 0.0


func _draw() -> void:
	var gone := tail_px(d, _half.y * 2.0, after)
	_balls.add_bits(SnowBalls.Kind.PUFF)  # 가루는 덩이 뒤에
	for b in _big:
		var at := _spot(b)
		var y := at.y + _half.y
		var r := b.z * clampf(y / b.z + 0.2, 0.0, 1.0) * (1.0 - smoothstep(b.y - 24.0, b.y + 30.0, gone))
		var hop := absf(sin(_front / (b.z * 1.6) + b.w * TAU)) * minf(HOP, b.z * 0.5) if y < b.y else 0.0
		_balls.add(SnowBalls.Kind.SHADE, at + Vector2(0, r * 0.22), r * 1.12, 0.0, b.w)
		_balls.add(SnowBalls.Kind.BALL, at - Vector2(0, hop), r, y / (TAU * b.z), b.w)
	_balls.add_bits(SnowBalls.Kind.BALL)
	_balls.flush(self)
