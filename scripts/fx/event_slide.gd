class_name EventSlide
extends Node2D
## 4군의 전장 눈사태 (31): 치기 바로 전 맞는 띠의 위 끝에서 눈이 쏟아져, 칠 때 앞 끝이 아래 끝에 닿는다 → 한 번 부딪혀 가루가 솟고 → 위(꼬리)부터 걷힌다.
## 눈의 몸과 눈덩이는 갈다합 필살과 같은 부품 (snow_mass · SnowBalls, 30). 옆과 뒤도 맞는 띠를 넘지 않는다. 그리기 둘.

const HOP := 14.0

var d: EventArtData
var after := -1.0
var _half := Vector2.ZERO
var _front := 0.0  # 위 끝에서 내려온 px
var _mass := Node2D.new()
var _balls := SnowBalls.new()
var _big: Array[Vector4] = []  # 옆 자리, 뒤처짐, 반지름, 씨


static func make(a: EventArtData, at: Vector2, half: Vector2) -> EventSlide:
	var v := EventSlide.new()
	v.d = a
	v._half = half
	v.position = at
	v.material = a.slide.material(SnowBalls.SHADER)
	v._mass.show_behind_parent = true
	v._mass.material = a.slide.material(SnowBalls.MASS)
	(v._mass.material as ShaderMaterial).set_shader_parameter("cell", Vector2(72, 56))  # 필살보다 낮은 눈
	v._mass.draw.connect(v._draw_mass)
	v.add_child(v._mass)
	for i in a.balls:
		var r := VfxRng.range_f(a.ball_px.x, a.ball_px.y)
		var side := ((i + VfxRng.range_f(0.2, 0.8)) / a.balls - 0.5) * 2.0 * (half.x - 12.0)
		v._big.append(Vector4(clampf(side, r - half.x, half.x - r), VfxRng.range_f(0.0, 60.0), r, VfxRng.f()))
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
		for i in 3:
			_balls.toss(SnowBalls.Kind.BALL, at, Vector2(VfxRng.range_f(-120.0, 120.0), -VfxRng.range_f(90.0, 240.0)), VfxRng.range_f(0.2, 0.4) * b.z, VfxRng.range_f(0.35, 0.55), 800.0, 0.6)
		_balls.toss(SnowBalls.Kind.PUFF, at, Vector2(VfxRng.range_f(-40.0, 40.0), -VfxRng.range_f(30.0, 90.0)), b.z * 1.1, VfxRng.range_f(0.4, 0.65), 0.0, 1.6, 0.6)


## 눈이 남은 길이 px (순수): 친 뒤 stay초 덮여 있다가 위 끝부터 걷힌다.
static func left_px(a: EventArtData, full: float, t: float) -> float:
	return full * (1.0 - smoothstep(0.0, a.clear_time, t - a.stay_time)) if t >= 0.0 else full


func _process(delta: float) -> void:
	if after >= 0.0:
		after += delta
	if not visible:
		return
	_balls.step(delta)
	for b in _balls.bits:  # 튄 조각도 맞는 띠 안에
		b.at.x = clampf(b.at.x, b.r - _half.x, _half.x - b.r)
		b.at.y = minf(b.at.y, _half.y - b.r)
	var m := _mass.material as ShaderMaterial
	_mass.position = Vector2(0, _front - _half.y)
	m.set_shader_parameter("half_w", _half.x + 4.0)
	m.set_shader_parameter("back", minf(_front, left_px(d, _half.y * 2.0, after)))
	m.set_shader_parameter("depth", 1000.0)
	m.set_shader_parameter("scroll", _front * 0.3)
	m.set_shader_parameter("flash", clampf(1.0 - after / 0.13, 0.0, 1.0) if after >= 0.0 else 0.0)
	queue_redraw()


## 눈덩이의 가운데: 앞 끝도 옆 끝도 넘지 않는다.
func _spot(b: Vector4) -> Vector2:
	return Vector2(b.x, maxf(_front - b.y - b.z, b.z * 0.5) - _half.y)


func _draw_mass() -> void:
	var h := _half.y * 2.0
	var w := _half.x + 4.0
	RenderingServer.canvas_item_add_triangle_array(_mass.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
		PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w, 0), Vector2(-w, 0)]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
		PackedVector2Array([Vector2(-w, h), Vector2(w, h), Vector2(w, 0), Vector2(-w, 0)]))


func _draw() -> void:
	var left := 1.0 - smoothstep(0.05, 0.3, after)
	for b in _big:
		var r := b.z * left * clampf(_front / 60.0, 0.3, 1.0)
		var at := _spot(b)
		var hop := absf(sin(_front / (b.z * 1.6) + b.w * TAU)) * HOP if after < 0.0 else 0.0
		_balls.add(SnowBalls.Kind.SHADE, at + Vector2(0, r * 0.3), r * 1.1, 0.0, b.w)
		_balls.add(SnowBalls.Kind.BALL, at - Vector2(0, hop), r, _front / (TAU * b.z), b.w)
	_balls.add_bits(SnowBalls.Kind.PUFF)
	_balls.add_bits(SnowBalls.Kind.BALL)
	_balls.flush(self)
