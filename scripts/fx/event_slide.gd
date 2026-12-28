class_name EventSlide
extends Node2D
## 4군 전장 눈사태의 구르는 눈덩이 (31, 35 새로): 덩이가 위에서 튀어 들어와 → 눈을 묻혀 커지며 구르고 (돈 만큼 = 간 만큼), 앞에서 눈이 두 갈래로 갈라지고,
## 지나간 데는 덩이만큼 넓어지는 고랑이 파인다 → 칠 때 저마다의 자리에서 깨져 조각이 튀었다 떨어져 놓이고, 낮은 눈안개가 깔렸다 가라앉는다 → 고랑을 따라 아래부터 녹는다.
## 덩이·조각은 맞는 띠의 옆과 아래를 넘지 않는다 (위에서 들어오는 동안만 띠 위에 떠 있다). 판정은 BattleEvent. 그리기 하나 (SnowRollMesh). 난수는 VfxRng.

const STEP := 14.0  ## 고랑 점 사이 px
const PULL := 900.0  ## 튄 조각을 당기는 힘 px/s²

var d: EventArtData
var after := -1.0
var bits: Array[Bit] = []
var _half := Vector2.ZERO
var _left := 99.0  # 치기까지 초
var _mesh := SnowRollMesh.new()
var _big: Array[Vector4] = []  # 옆 자리, 멈출 자리 (위 끝에서 px), 반지름, 씨
var _landed: Array[bool] = []


## 튄 조각이나 눈안개. at = 땅의 자리, h = 떠 있는 높이.
class Bit:
	extends RefCounted
	var mist := false
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var h := 0.0
	var up := 0.0
	var r := 10.0
	var turn := 0.0
	var spin := 0.0
	var seed := 0.0
	var life := 9.0
	var t := 0.0


static func make(a: EventArtData, at: Vector2, half: Vector2) -> EventSlide:
	var v := EventSlide.new()
	v.d = a
	v._half = half
	v.position = at
	v.material = a.slide.material(SnowRollMesh.SHADER)
	for g: Array in [[a.big, a.big_px], [a.mid, a.mid_px]]:
		var n: int = g[0]
		for i in n:
			var r := VfxRng.range_f((g[1] as Vector2).x, (g[1] as Vector2).y)
			var side := ((i + VfxRng.range_f(0.05, 0.95)) / n - 0.5) * 2.0 * half.x
			v._big.append(Vector4(clampf(side, r - half.x, half.x - r), VfxRng.range_f(minf(maxf(r, half.y * 0.45), half.y * 2.0 - r), half.y * 2.0 - r), r, VfxRng.f()))
	v._big.sort_custom(func(p: Vector4, q: Vector4) -> bool: return p.y + p.z < q.y + q.z)  # 아래 것이 앞에
	v._landed.resize(v._big.size())
	v.visible = false
	return v


## 앞 끝이 내려온 몫 (순수): 치기 left초 전. 처음엔 천천히, 갈수록 빠르게.
static func fell(a: EventArtData, left: float) -> float:
	return pow(clampf(1.0 - left / maxf(a.fall_time, 0.01), 0.0, 1.0), 1.5)


## 덩이가 굴러온 px (순수): 저마다 조금씩 다른 때에 떠나 모두 칠 때 멈춘다. 갈수록 빠르다.
static func rolled(a: EventArtData, b: Vector4, left: float) -> float:
	var t := a.roll_time * (0.55 + 0.45 * fposmod(b.w * 7.13, 1.0))
	return (a.run_up + b.y) * pow(clampf(1.0 - left / maxf(t, 0.01), 0.0, 1.0), 1.35)


## 지금 반지름 (순수): 눈을 묻혀 커진다.
static func grown(a: EventArtData, b: Vector4, px: float) -> float:
	return b.z * lerpf(a.grow_from, 1.0, smoothstep(0.0, 1.0, px / maxf(a.run_up + b.y, 1.0)))


## 땅에서 떠 있는 높이 (순수): 위에서 떨어져 들어와 두어 번 낮게 튄다. 멈출 때 0.
static func lift(a: EventArtData, b: Vector4, px: float) -> float:
	if px < a.run_up:
		return a.drop_px * (1.0 - pow(px / maxf(a.run_up, 1.0), 2.0))
	var k := (px - a.run_up) / maxf(b.y, 1.0)
	return absf(sin(PI * 2.0 * k)) * b.z * 0.34 * (1.0 - k)


func fall(left: float) -> void:
	_left = left
	visible = left < d.roll_time


func strike() -> void:
	after = 0.0
	_left = 0.0
	visible = true
	for i in _big.size():
		var b := _big[i]
		var at := _spot(b)
		for k in (d.shards if b.z >= d.big_px.x else ceili(d.shards * 0.5)):  # 깨진 조각: 굴러가던 쪽으로 더 세게
			var way := Vector2.from_angle(PI * 0.5 + VfxRng.range_f(-1.9, 1.9))
			var c := _bit(at + way * b.z * 0.3, way * VfxRng.range_f(90.0, 330.0) * Vector2(1.0, 0.7), VfxRng.range_f(0.16, 0.44) * b.z, false)
			c.h = VfxRng.range_f(0.1, 0.8) * b.z
			c.up = VfxRng.range_f(150.0, 400.0)
		_mist(at + Vector2(0, b.z * 0.2), b.z * VfxRng.range_f(1.3, 1.7), 170.0)


func _bit(at: Vector2, vel: Vector2, r: float, mist: bool) -> Bit:
	var b := Bit.new()
	b.at = at
	b.vel = vel
	b.r = r
	b.mist = mist
	b.seed = VfxRng.f()
	b.turn = VfxRng.f()
	b.spin = VfxRng.range_f(-2.2, 2.2)
	bits.append(b)
	return b


## 낮게 깔리는 눈안개 하나: 옆으로 번지다 가라앉는다.
func _mist(at: Vector2, r: float, speed: float) -> void:
	_bit(at, Vector2(VfxRng.range_f(-1.0, 1.0) * speed, VfxRng.range_f(-0.1, 0.3) * speed), r, true).life = VfxRng.range_f(0.6, 0.82)


func _process(delta: float) -> void:
	if after >= 0.0:
		after += delta
	if not visible:
		return
	if after < 0.0:
		for i in _big.size():
			var px := rolled(d, _big[i], _left)
			if not _landed[i] and px >= d.run_up:  # 땅에 처음 닿음: 눈이 푹 튄다
				_landed[i] = true
				var at := Vector2(_big[i].x, -_half.y + 4.0)
				_mist(at + Vector2(0.0, VfxRng.range_f(0.0, 34.0)), _big[i].z * VfxRng.range_f(0.5, 0.9), 60.0)
				bits[-1].life = 0.3
				for k in 3:
					var c := _bit(at, Vector2(VfxRng.range_f(-120.0, 120.0), VfxRng.range_f(10.0, 90.0)), VfxRng.range_f(4.0, 9.0), false)
					c.up = VfxRng.range_f(120.0, 230.0)
	for b in bits:
		_move(b, delta)
	bits = bits.filter(func(b: Bit) -> bool: return b.t < b.life)
	queue_redraw()


func _move(b: Bit, delta: float) -> void:
	b.t += delta
	b.at += b.vel * delta
	if b.mist:
		b.vel *= maxf(1.0 - 3.2 * delta, 0.0)
		return
	b.up -= PULL * delta
	b.h += b.up * delta
	if b.h > 0.0:
		b.turn += b.spin * delta
	elif b.up < 0.0:  # 닿음: 한 번 낮게 튀고 놓인다
		b.h = 0.0
		b.up = -b.up * 0.24 if b.up < -140.0 else 0.0
		b.vel *= 0.35 if b.up > 0.0 else 0.0
	b.at.x = clampf(b.at.x, b.r - _half.x, _half.x - b.r)  # 맞는 띠 안에
	b.at.y = minf(b.at.y, _half.y - b.r)


## 눈덩이가 땅에 닿는 가운데. 옆 끝도 아래 끝도 넘지 않는다.
func _spot(b: Vector4) -> Vector2:
	return Vector2(b.x, rolled(d, b, _left) - d.run_up - _half.y)


## 녹는 줄이 아래 끝에서 올라온 px (순수): 덮여 있다가 아래부터. 덩이는 이 줄이 지나면 작아져 없어진다.
static func tail_px(a: EventArtData, full: float, t: float) -> float:
	return full * 1.2 * smoothstep(0.0, a.clear_time, t - a.stay_time) if t >= 0.0 else 0.0


## 녹는 줄이 땅의 y를 지난 뒤 남은 몫.
func _kept(y: float, gone: float) -> float:
	var up := _half.y - y
	return 1.0 - smoothstep(up - 24.0, up + 46.0, gone)


func _draw() -> void:
	var gone := tail_px(d, _half.y * 2.0, after)
	for b in _big:
		var px := rolled(d, b, _left)
		if px > d.run_up:
			_mesh.furrow(_path(b, px), b.w, _half.y - gone, 1.0)
	for b in bits:
		if not b.mist:
			_mesh.quad(SnowRollMesh.Kind.SHADE, b.at + Vector2(2.0, b.r * 0.5), Vector2(b.r * 1.15, b.r * 0.6), Color(0.0, b.seed, 0.0, 0.8 * _kept(b.at.y, gone)))
	for b in _big:
		_boulder(b, gone)
	for b in bits:
		if not b.mist:
			_mesh.clod(b.at - Vector2(0.0, b.h), b.r * _kept(b.at.y, gone), b.turn, b.seed, 0.0, 1.0, b.seed * TAU)
	for b in bits:
		if b.mist:
			var k := b.t / b.life
			var r := b.r * (0.62 + 0.75 * sqrt(k))
			_mesh.quad(SnowRollMesh.Kind.MIST, b.at + Vector2(0.0, -r * 0.16 * (1.0 - k)), Vector2(r, r * 0.5), Color(k, b.seed, 0.0, 0.9))
	_mesh.flush(self)


func _boulder(b: Vector4, gone: float) -> void:
	var px := rolled(d, b, _left)
	if px <= 1.0:
		return
	var at := _spot(b)
	var r := grown(d, b, px)
	var up := lift(d, b, px)
	var seen := smoothstep(0.0, 0.25, px / maxf(d.run_up, 1.0))
	if after >= 0.0:  # 깨짐: 몸은 푹 주저앉아 남은 덩이가 된다
		var k := smoothstep(0.0, 0.1, after)
		r *= lerpf(1.0, 0.62, k)
		at.y += b.z * 0.3 * k
		seen = _kept(at.y, gone)
		r *= seen
	_mesh.quad(SnowRollMesh.Kind.SHADE, at + Vector2(r * 0.12, r * 0.62), Vector2(r * 1.2, r * 0.55) * (1.0 - 0.3 * minf(up / 80.0, 1.0)), Color(0.0, b.w, 0.0, seen * (1.0 - 0.5 * minf(up / 80.0, 1.0))))
	_mesh.clod(at - Vector2(0.0, up), r, px / (TAU * r), b.w, 1.0 if after < 0.0 else lerpf(1.0, 0.25, smoothstep(0.0, 0.1, after)), seen)
	if after < 0.0 and up < r * 0.3:
		_mesh.plume(at + Vector2(0.0, r * 0.45), r, px, b.w, smoothstep(d.run_up, d.run_up + 50.0, px) * (1.0 - up / (r * 0.3)))


## 띠 위 끝부터 지금 자리까지의 고랑: 그때의 반지름만큼 넓다. 떠 있던 데는 가늘다.
func _path(b: Vector4, px: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(ceili((px - d.run_up) / STEP), 1)
	for i in n + 1:
		var q := lerpf(d.run_up, px, float(i) / n)
		var r := grown(d, b, q)
		out.append(Vector3(b.x, q - d.run_up - _half.y + r * 0.35, r * lerpf(0.86, 0.5, minf(lift(d, b, q) / (b.z * 0.34), 1.0))))
	return out
