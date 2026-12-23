class_name PilsalPolePin
extends Node2D
## 와키 기꺾의 까닭 (사용자 12-23 '당위성'): 마지막 군기를 꺾으면 그 깃대가 돌며 날아가 와키의 옷자락을 갑판에 박고, 기꺾 동안 박힌 채 떤다.
## 기꺾이 끝나면 옷자락을 잡아채 깃대가 뽑혀 쓰러진다. 판정·시간은 그대로 (그림만). 모두 움직이는 붓 획 — 깃대·찢긴 깃발·옷자락이 저마다 줄(VerletRope)이다.

const FROM := &"pilsal_pole_from"  # 우두머리 meta: 마지막에 꺾인 군기 자리
const FLY := 0.32
const ARC := 170.0
const SPIN := 1.25  # 날아가며 도는 바퀴
const LEN := 250.0
const LEAN := 0.32  # 박힌 뒤 기울기 (라디안, 와키 바깥쪽으로)
const OUT := 0.6  # 뽑혀 쓰러지는 초
const FADE := 0.35
const STEP := 1.0 / 60.0
const INK := Color(0.05, 0.05, 0.07)
const WOOD := Color(0.5, 0.36, 0.22)
const CLOTH := Color(0.44, 0.29, 0.21)  # 그의 군기 천 (밤색)
const STRIPE := Color(0.88, 0.84, 0.74)
const ROBE := Color(0.62, 0.1, 0.12)  # 그의 붉은 전포
const TATTERS: Array[float] = [0.7, 0.85, 1.0]  # 찢긴 깃발 가닥이 달린 자리 (깃대의 몫)
const HEM_W := 62.0  # 옷자락이 몸에서 나오는 폭 (박힌 자리에선 한 점)

var boss: WeakRef
var start := Vector2.ZERO
var pin := Vector2.ZERO  # 갑판에 박히는 자리
var side := 1.0
var _t := 0.0
var _debt := 0.0
var _pole: StiffRope
var _flags: Array[VerletRope] = []
var _hem := VerletRope.new()
var _landed := false
var _freed := -1.0


## 기꺾이 열렸다 (BossPilsalAnswer.break_now): 군기를 꺾어 연 것이면 깃대를 날린다. 군기 답이 아닌 대장은 그대로.
static func on_break(e: Enemy) -> PilsalPolePin:
	if e == null or not e.has_meta(FROM):
		return null
	var from: Vector2 = e.get_meta(FROM)
	e.remove_meta(FROM)
	if GameTime.clock.is_valid() or e.get_parent() == null or not BossBreak.broken(e):
		return null
	var n := PilsalPolePin.new()
	n.setup(e, from)
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO
	if Feedback.instance:
		Feedback.instance.play(&"slash", 0.0, 0.8)
	return n


func setup(e: Enemy, from: Vector2) -> void:
	boss = weakref(e)
	start = from
	side = 1.0 if from.x >= e.global_position.x else -1.0
	pin = e.global_position + Vector2(side * (e.body_radius * e.size_mult + 34.0), 26.0)
	var ends := rod()
	_pole = StiffRope.make(ends[0], ends[1], 6, Vector2(0.97, 0.22))
	for k in TATTERS.size():
		var rag := VerletRope.new()
		rag.gravity = Vector2(0, 620.0)
		rag.damping = 0.94
		var at := ends[0].lerp(ends[1], TATTERS[k])
		rag.reset(at, at + Vector2(-side * (74.0 - 12.0 * k), 6.0), 5)
		_flags.append(rag)
	_hem.gravity = Vector2(0, 420.0)
	_hem.damping = 0.9
	_hem.pin_tail = true
	_hem.reset(hip(), pin, 6, 1.04)


func _boss() -> Enemy:
	var e := boss.get_ref() as Enemy if boss else null
	return e if e and is_instance_valid(e) else null


## 옷자락이 몸에서 나오는 자리.
func hip() -> Vector2:
	var e := _boss()
	return e.global_position + Vector2(side * e.body_radius * e.size_mult * 0.45, -26.0) if e else pin


## 휘지 않은 깃대의 밑·끝: 돌며 날아가다 박히고, 뽑히면 바깥으로 넘어진다.
func rod() -> PackedVector2Array:
	var rest := Vector2(side * sin(LEAN), -cos(LEAN)) * LEN
	if _freed >= 0.0:
		var k := clampf((_t - _freed) / OUT, 0.0, 1.0)
		var foot := pin + Vector2(side * 46.0 * k, -sin(k * PI) * 34.0)
		return PackedVector2Array([foot, foot + rest.rotated(side * (PI * 0.5 - LEAN) * k * k)])
	var k := clampf(_t / FLY, 0.0, 1.0)
	if k >= 1.0:
		return PackedVector2Array([pin, pin + rest])
	var mid := start.lerp(pin + rest * 0.5, k) - Vector2(0, sin(k * PI) * ARC)
	var turn := -side * TAU * SPIN * (1.0 - k)
	var half := rest.rotated(turn) * 0.5
	return PackedVector2Array([mid - half, mid + half])


func _process(delta: float) -> void:
	z_index = PilsalPayoff.layer_of(_boss())
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:
		_debt -= STEP
		advance()
	if _freed >= 0.0 and _t - _freed >= OUT + FADE:
		queue_free()
		return
	queue_redraw()


## 한 걸음 (1/60초).
func advance() -> void:
	_t += STEP
	var e := _boss()
	if not _landed and _t >= FLY:
		_landed = true
		_pole.jolt(Vector2(-side * 26.0, 0.0))
		if Feedback.instance:
			Feedback.instance.play(&"e_heavy", 0.0, 1.25)
			Feedback.instance.add_trauma(0.45, Vector2(0, 1))
	if _freed < 0.0 and _landed and (e == null or not BossBreak.broken(e)):
		_freed = _t  # 기꺾 끝: 옷자락을 잡아챈다
		_pole.jolt(Vector2(-side * 34.0, -8.0))
	var ends := rod()
	_pole.follow(STEP, ends[0], ends[1])
	for k in _flags.size():
		_flags[k].step(STEP, on_pole(TATTERS[k]), Vector2.ZERO)
		if _landed:  # 바닷바람: 가닥이 한쪽으로 나부낀다
			for i in range(1, _flags[k].points.size()):
				_flags[k].push(i, Vector2(side * (0.55 + 0.35 * sin(_t * 7.0 + k + i * 0.8)), -0.12))
	if _landed and _freed < 0.0:
		var tug := maxf(sin(_t * TAU * 0.9), 0.0)  # 숨 몰아쉴 때마다 팽팽해지며 깃대를 흔든다
		_hem.set_length(hip().distance_to(pin) * (1.05 - 0.05 * tug))
		if tug > 0.98:
			_pole.push(_pole.points.size() - 1, Vector2(-side * 1.6, 0.0))
		_hem.step(STEP, hip(), pin)


## 휜 깃대 위 u(0 밑 ~ 1 끝) 자리.
func on_pole(u: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * (_pole.points.size() - 1)
	var i := mini(int(x), _pole.points.size() - 2)
	return _pole.points[i].lerp(_pole.points[i + 1], x - i)


func _draw() -> void:
	if _pole == null:
		return
	var f := 1.0 if _freed < 0.0 else 1.0 - clampf((_t - _freed - OUT) / FADE, 0.0, 1.0)
	if _landed and _freed < 0.0:
		_robe()
	for k in _flags.size():
		_ribbon(_flags[k].points, 46.0, 20.0, CLOTH, f)
	_ribbon(_flags[1].points, 9.0, 4.0, STRIPE, f)
	_ribbon(_pole.points, 20.0, 13.0, WOOD, f)
	if _landed:  # 박힌 자리: 갑판에 갈라진 짧은 획 둘
		var open := clampf((_t - FLY) / 0.08, 0.0, 1.0)
		for a: float in [0.25, PI - 0.4]:
			var way := Vector2(cos(a), sin(a) * 0.45)
			InkPaint.along(self, InkPaint.STROKE, pin, pin + way * 62.0 * open, 9.0, Color(INK, 0.85 * f))


## 옷자락: 몸에서 넓게 나와 박힌 한 점으로 모이는 붓 획 다섯 (주름).
func _robe() -> void:
	var n := _hem.points.size() - 1
	var out := (pin - _hem.points[0]).orthogonal().normalized()
	for pass_i in 2:
		for k in 5:
			var fold := PackedVector2Array()
			for i in n + 1:
				fold.append(_hem.points[i] + out * (float(k) - 2.0) * 0.25 * HEM_W * (1.0 - float(i) / n))
			for i in n:
				var w := lerpf(24.0, 9.0, float(i) / n)
				InkPaint.along(self, InkPaint.STROKE, fold[i], fold[i + 1], w * (1.5 if pass_i == 0 else 1.0), Color(INK if pass_i == 0 else ROBE.darkened(0.16 * (k % 2)), 1.0), 0.12)


## 줄 하나를 이어진 붓 획으로 (먹 밑획 + 색), 밑에서 끝으로 가늘어진다.
func _ribbon(pts: PackedVector2Array, w0: float, w1: float, col: Color, f: float) -> void:
	var n := pts.size() - 1
	for pass_i in 2:
		for i in n:
			var w := lerpf(w0, w1, float(i) / maxi(n - 1, 1))
			InkPaint.along(self, InkPaint.BAR_FILL, pts[i], pts[i + 1], w * (1.45 if pass_i == 0 else 0.92), Color(INK if pass_i == 0 else col, f), 0.08)
