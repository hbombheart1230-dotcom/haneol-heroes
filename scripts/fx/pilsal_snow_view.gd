class_name PilsalSnowView
extends Node2D
## 갈다합 필살 '고함에 무너지는 눈' (12-23 사용자 '기꺾 당위성', 30에 다시 그림): 답 창 내내 화면 위에 두꺼운 처마눈이 매달려 쌓인다.
## 고함마다 금이 벌어지고 토막이 어긋나 내려앉으며 그 틈으로 눈이 쏟아진다.
##   풀면 (가만히)  처마가 덩이로 부서져 갈다합 발 둘레에 쌓인다 → 그로기.
##   못 풀면        매달려 있다가 범위가 굳을 때 부서지고, 영웅 쪽 눈사태(SnowSlide)가 이어받는다.
## 같은 눈이 누구에게 떨어지느냐로 읽히게: 둘 다 같은 자료(SnowSlideData). 그림만 — 때는 PilsalStillAnswer가 정한다.

const TALL := 760.0  # 처마 몸의 높이 (화면 밖까지)
const ROOM := 80.0  # 토막이 내려앉을 자리
const CRY := 0.4  # 고함 획이 머무는 시간
const SNOW := Color(0.96, 0.985, 1.0, 0.95)

var boss: Enemy
var answer: PilsalStillAnswer
var d: SnowSlideData
var _t := 0.0
var _cracked: Array[float] = []  # 금이 간 때
var _cry := -9.0
var _cry_n := 0
var _shake := 0.0
var _wide := 900.0
var _fall := 0.0  # 떨어지는 데 걸리는 시간 (0 = 매달림)
var _fell := 0.0
var _after := -1.0  # 닿은 뒤 초
var _cut := false  # 떨어지는 사이 끊겼다
var _left := -1.0  # 못 풀고 창이 끝난 뒤
var _gone := -1.0  # 처마가 부서지기 시작한 뒤 초
var _break := 0.3  # 처마가 다 부서지는 초
var _emit := 0.0
var _mass: Node2D
var _bits: Node2D  # 떨어지는 덩이·가루 (몸 위)
var _pile: Node2D  # 쌓인 눈 (몸 아래)
var _balls := SnowBalls.new()
var _heap := SnowBalls.new()
var _from := PackedVector2Array()  # 떨어지는 덩이: 떠난 자리 → 닿을 자리, (반지름, 늦음, 씨)
var _to := PackedVector2Array()
var _feet := Vector2.ZERO  # 닿을 때 대장의 발
var _how: Array[Vector3] = []


static func make(e: Enemy, a: PilsalStillAnswer) -> PilsalSnowView:
	if GameTime.clock.is_valid() or e.get_parent() == null or a.rule.still_snow == null:
		return null
	var v := PilsalSnowView.new()
	v.boss = e
	v.answer = a
	v.d = a.rule.still_snow
	v.z_as_relative = false
	v.z_index = 6
	e.get_parent().add_child(v)
	v._mass = Node2D.new()
	v._mass.show_behind_parent = true
	v._mass.material = v.d.material(SnowBalls.MASS)
	(v._mass.material as ShaderMaterial).set_shader_parameter("under", 1.0)
	(v._mass.material as ShaderMaterial).set_shader_parameter("cell", Vector2(190, 92))
	(v._mass.material as ShaderMaterial).set_shader_parameter("depth", TALL * 3.0)
	v._mass.draw.connect(v._draw_mass)
	v.add_child(v._mass)
	v._bits = v._layer(v._draw_bits)
	v._bits.top_level = true  # 세상 자리로
	v._bits.z_as_relative = false
	v._bits.z_index = 6
	v.add_child(v._bits)
	v._place()
	return v


func _layer(draw_it: Callable) -> Node2D:
	var n := Node2D.new()
	n.material = d.material(SnowBalls.SHADER)
	n.draw.connect(draw_it)
	return n


func _exit_tree() -> void:
	if is_instance_valid(_pile):
		_pile.queue_free()


## n번째 고함 (1부터): 금 하나 더 벌어지고 처마가 흔들린다. 갈수록 세게.
func shout(n: int) -> void:
	_cry = _t
	_cry_n = n
	_shake = 5.0 * n
	if n > _cracked.size() and _cracked.size() < 3:
		_cracked.append(_t)
		_spill(_cracked.size() - 1, 7 + 4 * n)
	var fb := Feedback.instance
	if fb:
		fb.play_db(&"v_boss_cry", -8.0 + 4.0 * n, 1.1 - 0.1 * n)  # 갈수록 크고 낮게
		fb.play_db(&"gugak_buk", -4.0 + 2.0 * n, 0.95 - 0.1 * n)
		fb.add_trauma(0.12 * n)


## 다 가만히 있었다: 처마가 부서져 secs초 동안 갈다합에게 떨어진다.
func fall(secs: float) -> void:
	_fall = maxf(secs, 0.05)
	_crumble(_fall * 0.7)
	var ring := boss.body_radius * EnemySprite.look(boss)
	for i in d.chunks:
		var u := (i + VfxRng.range_f(0.2, 0.8)) / d.chunks
		_from.append(Vector2(boss.global_position.x + (-1.0 if u < 0.5 else 1.0) * ring * VfxRng.range_f(1.3, 2.8), position.y - VfxRng.range_f(0.0, 120.0)))
		_to.append(boss.global_position + heap_spot(u, ring, VfxRng.f()))
		_how.append(Vector3(VfxRng.range_f(d.chunk_px.x, d.chunk_px.y), VfxRng.range_f(0.0, 0.5), VfxRng.f()))


## i번째 덩이가 쌓일 자리 (순수, 발에서): 발 둘레의 납작한 반 고리 — 옆과 앞에 두껍고 몸통 자리는 비운다. u·far = 0~1.
static func heap_spot(u: float, ring: float, far: float) -> Vector2:
	var a := lerpf(PI * 1.12, -PI * 0.12, u)
	return Vector2(cos(a) * ring * lerpf(1.05, 1.75, far), sin(a) * ring * lerpf(0.42, 0.72, far) + ring * 0.1)


## 답이 끝났다. 이미 무너지던 눈은 (떨어지는 사이 필살이 끊겨도) 마저 떨어져 쌓인다.
func release(solved: bool) -> void:
	if solved and _after < 0.0:
		_land()
	elif not solved and _fall > 0.0:
		_cut = true
	elif not solved:
		_left = 0.0


func _land() -> void:
	_after = 0.0
	_feet = boss.global_position if is_instance_valid(boss) else Vector2.ZERO
	for i in _to.size():  # 닿는 자리마다 가루가 낮게 퍼지고 조각이 튄다
		var out := (_to[i] - boss.global_position).normalized() if is_instance_valid(boss) else Vector2.DOWN
		_balls.toss(SnowBalls.Kind.PUFF, _to[i], out * VfxRng.range_f(60.0, 190.0) + Vector2(0, -VfxRng.range_f(20.0, 60.0)), VfxRng.range_f(0.5, 0.8) * d.puff_px.x, VfxRng.range_f(0.4, 0.7), 0.0, 2.4, 0.8)
		_balls.toss(SnowBalls.Kind.BALL, _to[i], out * VfxRng.range_f(80.0, 260.0) + Vector2(0, -VfxRng.range_f(120.0, 300.0)), VfxRng.range_f(7.0, 15.0), 0.5, 1100.0)
	if is_inside_tree():
		_pile = _layer(_draw_pile)
		get_parent().add_child(_pile)
		_pile.global_transform = Transform2D.IDENTITY
		BossHitFx.below_bodies(get_parent(), _pile)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_kill", 0.0, 0.8)
		fb.play_db(&"e_heavy", 3.0, 0.65)
		fb.add_trauma(0.75)


func _crumble(secs: float) -> void:
	if _gone < 0.0:
		_gone = 0.0
		_break = maxf(secs, 0.05)


## 금 i의 밑단에서 눈이 쏟아진다.
func _spill(i: int, n: int) -> void:
	var at := position + Vector2(d.crack_at[i] * _wide, 0)
	for k in n:
		_balls.toss(SnowBalls.Kind.BALL, at + Vector2(VfxRng.range_f(-34.0, 34.0), VfxRng.range_f(-26.0, 20.0)), Vector2(VfxRng.range_f(-60.0, 60.0), VfxRng.range_f(0.0, 170.0)), VfxRng.range_f(5.0, 17.0), VfxRng.range_f(0.5, 0.8), 900.0)
	for k in n / 4:
		_balls.toss(SnowBalls.Kind.PUFF, at + Vector2(VfxRng.range_f(-40.0, 40.0), 0), Vector2(VfxRng.range_f(-30.0, 30.0), VfxRng.range_f(60.0, 170.0)), VfxRng.range_f(20.0, 34.0), VfxRng.range_f(0.5, 0.8), 0.0, 1.2, 0.9)


func _process(delta: float) -> void:
	_t += delta
	_shake = move_toward(_shake, 0.0, delta * 30.0)
	var done := _after > d.pile_sec if _fall > 0.0 else _gone > _break and _balls.bits.is_empty()
	if not is_instance_valid(boss) or done or _t > 40.0:
		queue_free()
		return
	if _fall > 0.0 and _after < 0.0:  # 싸움 시계로: 타격 멈춤이 끼어도 닿는 순간과 기꺾이 같은 때
		_fell = _fall - maxf(answer.fall_at - EnemyAttack.now_sec(), 0.0)
		if _cut and _fell >= _fall:
			_land()
	if _left >= 0.0:
		_left += delta
		if boss.has_meta(PilsalShapeFx.SWEEP) or not PilsalRange.active(boss) or _left > 9.0:  # 영웅 쪽 눈사태가 이어받았다 · 필살이 접혔다
			_crumble(0.35)
	if _gone >= 0.0:
		_gone += delta
	else:
		_emit += delta * 7.0 * _cracked.size()  # 벌어진 금에서 부슬부슬
		while _emit >= 1.0:
			_emit -= 1.0
			_spill(VfxRng.range_i(0, _cracked.size() - 1), 1)
	if _after >= 0.0:
		_after += delta
	_balls.step(delta)
	_place()


## 처마 밑단의 화면 높이 (순수): 쌓일수록 내려오되 대장 머리는 가리지 않는다.
static func hang_y(view: Rect2, piled: float, hang: Vector2, head_y: float) -> float:
	var y := view.position.y + view.size.y * lerpf(hang.x, hang.y, clampf(piled, 0.0, 1.0))
	return clampf(head_y - 24.0, view.position.y + view.size.y * 0.12, y) if head_y - 24.0 < y else y


func _place() -> void:
	if _gone < 0.0:
		var r := CameraView.rect(get_viewport())
		if r.size.y <= 0.0:
			r = Rect2(boss.global_position - Vector2(360, 640), Vector2(720, 1280))
		_wide = r.size.x
		var piled := clampf(_t / maxf(answer.rule.time, 0.1), 0.0, 1.0) * 0.4 + 0.2 * _cracked.size()
		var head := boss.global_position.y - boss.body_radius * EnemySprite.look(boss) * 2.4
		var born := (1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 2.0) - 1.0) * r.size.y * 0.3  # 위에서 밀려 나와 걸린다
		position = Vector2(r.get_center().x, hang_y(r, piled, d.hang, head) + born) + Vector2(sin(_t * 71.0), cos(_t * 57.0)) * _shake
	var m := _mass.material as ShaderMaterial
	var open := Vector3.ZERO
	for i in _cracked.size():
		open[i] = smoothstep(0.0, 0.16, _t - _cracked[i]) * (0.7 + 0.3 * smoothstep(0.0, 1.2, _t - _cracked[i]))
	m.set_shader_parameter("crack_x", d.crack_at * _wide)
	m.set_shader_parameter("crack", open)
	m.set_shader_parameter("drop", d.crack_drop)
	m.set_shader_parameter("keep", 1.0 - clampf(_gone / _break, 0.0, 1.0) if _gone >= 0.0 else 1.0)
	if _gone >= 0.0:
		_mass.position.y = 90.0 * pow(clampf(_gone / _break, 0.0, 1.0), 2.0)
	_mass.visible = _gone < _break
	queue_redraw()
	_bits.queue_redraw()
	if is_instance_valid(_pile):
		_pile.global_position = boss.global_position - _feet  # 휘청이며 밀려가는 대장을 눈이 따라간다 (PilsalSlumpIn)
		_pile.queue_redraw()


func _draw_mass() -> void:
	var w := 640.0
	var pts := PackedVector2Array([Vector2(-w, -TALL), Vector2(w, -TALL), Vector2(w, ROOM), Vector2(-w, ROOM)])
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2(p.x, -p.y))
	RenderingServer.canvas_item_add_triangle_array(_mass.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), pts, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), uvs)


## 떨어지는 덩이가 간 몫 (순수): 늦게 떠나도 같은 때 닿고, 떨어질수록 빠르다.
static func chunk_k(fell: float, late: float) -> float:
	var k := clampf((fell - late) / maxf(1.0 - late, 0.01), 0.0, 1.0)
	return k * k


## 떨어지는 덩이의 자리 (순수): 몸 양옆으로 떨어져 발치에서야 안으로 굴러든다 (몸을 가리지 않게).
static func chunk_at(from: Vector2, to: Vector2, ck: float) -> Vector2:
	return Vector2(lerpf(from.x, to.x, smoothstep(0.72, 1.0, ck)), lerpf(from.y, to.y, ck))


func _draw_bits() -> void:
	_balls.add_bits(SnowBalls.Kind.PUFF)
	if _fall > 0.0 and _after < 0.0:
		var k := clampf(_fell / _fall, 0.0, 1.0)
		for i in _to.size():
			var ck := chunk_k(k, _how[i].y)
			_balls.add(SnowBalls.Kind.SHADE, _to[i], _how[i].x * (0.5 + 0.7 * ck), 0.0, _how[i].z, 0.0, ck, 0.5)
		for i in _to.size():
			var ck := chunk_k(k, _how[i].y)
			_balls.add(SnowBalls.Kind.BALL, chunk_at(_from[i], _to[i], ck), _how[i].x * minf(k * 6.0, 1.0), ck * 0.6 + _how[i].z, _how[i].z)
	_balls.add_bits(SnowBalls.Kind.BALL)
	_balls.flush(_bits)


## 발 둘레에 쌓인 눈: 닿을 때 눌렸다가 서고, 끝에는 작아지며 녹는다.
func _draw_pile() -> void:
	var melt := 1.0 - smoothstep(d.pile_sec * 0.72, d.pile_sec, _after)
	var sit := 1.0 - 0.3 * exp(-_after * 16.0)
	for i in _to.size():
		_heap.add(SnowBalls.Kind.SHADE, _to[i] + Vector2(0, _how[i].x * 0.4), _how[i].x * 1.35 * melt, 0.0, _how[i].z, 0.0, 1.0, 0.5)
	for i in _to.size():
		_heap.add(SnowBalls.Kind.BALL, _to[i], _how[i].x * 1.12 * melt, 0.6 + _how[i].z, _how[i].z, 0.5 * exp(-_after * 14.0), 1.0, 0.78 * sit)
	_heap.flush(_pile)


## 입에서 처마로 솟는 고함 획 셋.
func _draw() -> void:
	var age := _t - _cry
	if age >= CRY or _gone >= 0.0:
		return
	var mouth := boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 1.7) - position
	var a := 1.0 - age / CRY
	var far := 46.0 + 26.0 * _cry_n
	for i in 3:
		var way := Vector2.UP.rotated(deg_to_rad(-26.0 + 26.0 * i))
		var at := mouth + way * (24.0 + far * (1.0 - a * a))
		InkPaint.along(self, InkPaint.STROKE, at, at + way * far * 0.8 * a, 8.0 + 4.0 * _cry_n, Color(SNOW, SNOW.a * a))
