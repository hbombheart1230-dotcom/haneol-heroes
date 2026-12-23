class_name PilsalLassoView
extends Node2D
## 갈로한 올가미 그림 (12-23 사용자 "밧줄 완전 구려" → 그림 없이 움직이는 줄): 머리 위에서 돌던 올가미가 날아와 허리에 걸리고, 허리와 다리 사이의 밧줄이
## 늘어지면 땅에 끌리고(흙먼지) 당기면 팽팽히 떤다. 1/3 돌 때마다 다리에 고리가 한 겹씩 조여 쌓이고, 땅에는 달릴 길(LassoPathArt).
## 그리기 셋: 길 · 몸 뒤 밧줄 · 몸 앞 밧줄. 몸의 휘청·넘어짐은 PilsalLassoBody. 막대·글 없음.

const WIDE := 21.0  ## 먹 테까지 (밧줄 몸은 이 2/3)
const JOINTS := 15
const STEP := 1.0 / 60.0
const WAIST := Vector2(0, -50)
const COIL_FLAT := 0.34
const SNAP := 0.24  ## 고리 한 겹이 조여드는 시간
const LET_GO := 0.42
const HELD_MAX := 6.0
const DUST := Color(0.88, 0.77, 0.57, 0.6)

var boss: Enemy
var answer: PilsalLassoAnswer
var rope: DragRope
var path: LassoPathArt
var last_dust := 0.0
var _front: Node2D
var _strand := [RopeStrand.new(), RopeStrand.new()]  # 몸 뒤 · 몸 앞
var _t := 0.0
var _debt := 0.0
var _slack := 1.1
var _taut := 0.0  # 당겨져 떠는 남은 시간
var _caught := -1.0
var _coils := PackedFloat32Array()  # 겹마다 조인 때
var _puffs: Array[Dictionary] = []
var _end := -1.0
var _tight := false
var _landed := false
var _loose := -1.0  # 고리가 터져 풀린 때


static func make(e: Enemy, a: PilsalLassoAnswer) -> PilsalLassoView:
	if GameTime.clock.is_valid() or e.get_parent() == null:
		return null
	var v := PilsalLassoView.new()
	v.boss = e
	v.answer = a
	v.material = RopeStrand.material()
	v._front = Node2D.new()
	v._front.material = v.material
	v._front.z_as_relative = false
	v._front.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v._front.draw.connect(v._draw_front)
	v.path = LassoPathArt.new()
	v.path.show_behind_parent = true
	v.path.radius = a.rule.wrap_room_px
	v.path.sweep = deg_to_rad(a.rule.wrap_deg)
	v.path.side = a.open_side
	v.add_child(v.path)
	v.add_child(v._front)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 같은 층에서 몸보다 먼저 = 몸 뒤
	v.global_position = Vector2.ZERO
	PilsalMidCam.start(e)
	return v


## 끝: 다 감겼으면 넘어진 대장이 일어날 때까지 묶어 두고, 아니면 밧줄이 툭 떨어져 걷힘.
func release(tight: bool) -> void:
	_end = _t
	_tight = tight
	if rope:
		rope.pin_tail = false
		rope.set_length(rope.length() * 1.05)


## 한 겹 더 감겼다: 고리가 조여들고 밧줄이 채인다.
func tug(n: int) -> void:
	while _coils.size() < n:
		_coils.append(_t)
	_taut = 0.45
	_burst(feet(), 5, 46.0)
	var fb := Feedback.instance
	if fb:
		fb.play(&"mat_brush", 0.0, 0.62 + 0.12 * n)
		fb.play(&"mat_blunt", 0.0, 0.8)
		fb.add_trauma(0.3, Vector2(1, 0))


func _hero() -> Player:
	return MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null  # 밧줄이 걷히는 사이 대장이 사라질 수 있음


func _girth() -> float:
	return boss.body_radius * EnemySprite.look(boss)


func _tall() -> float:
	return absf(boss.data.sprite_offset.y) * EnemySprite.look(boss)


## 대장의 발 (넘어지면 옆으로 빠진다).
func feet() -> Vector2:
	return boss.global_position + PilsalLassoBody.foot_shift(boss, _tall())


## 다리 둘레 납작한 고리 위의 점: level = 겹 (0 = 발목), open = 벌어진 배.
func leg(angle: float, level: float, open: float = 1.0) -> Vector2:
	var r := _girth() * (0.80 - 0.05 * level) * open
	var at := Vector2(cos(angle) * r, sin(angle) * r * COIL_FLAT - 8.0 - 17.0 * level)
	return feet() + at.rotated(PilsalLassoBody.pose(boss).x)


func _hand() -> Vector2:
	return boss.global_position + Vector2(0, -_tall() * 2.0)


## 밧줄이 다리를 떠나는 자리.
func _exit() -> Vector2:
	return leg(answer.start_angle + answer.turned, minf(_coils.size(), 2.4))


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(boss):
		queue_free()
		return
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:
		_debt -= STEP
		_advance()
	for d in _puffs.duplicate():
		d["t"] += delta
		if d["t"] >= float(d["life"]):
			_puffs.erase(d)
	var body := PilsalLassoBody.of(boss)
	if body and _end < 0.0 and _coils.size() > body.tugs:  # 되돌아 풀렸다
		_coils.resize(body.tugs)
	_follow_path()
	if _end >= 0.0 and _over():
		queue_free()
		return
	queue_redraw()
	_front.queue_redraw()


func _over() -> bool:
	var since := _t - _end
	if not _tight:
		return since > LET_GO
	var b := PilsalLassoBody.of(boss)
	if b and b.fell_at >= 0.0 and not _landed and since >= PilsalLassoBody.FALL:
		_landed = true
		_burst(boss.global_position, 9, 95.0)
		if Feedback.instance:
			Feedback.instance.play(&"e_heavy", 0.0, 0.7)
			Feedback.instance.add_trauma(0.65, Vector2(0, 1))
	if _loose < 0.0 and (b == null or b.rose_at >= 0.0 or since > HELD_MAX or boss.health.is_dead()):
		_loose = _t
		_burst(feet(), 5, 50.0)
	return _loose >= 0.0 and _t - _loose > 0.4


func _follow_path() -> void:
	path.global_position = boss.global_position
	path.share = answer.share()
	path.fade = 1.0 if _end < 0.0 else clampf(1.0 - (_t - _end) / 0.35, 0.0, 1.0)
	var p := _hero()
	if answer.latched:
		path.from = answer.start_angle
		if absf(answer.turned) > 0.2:
			path.turn_to(signf(answer.turned))
	elif p:
		path.from = (p.global_position - boss.global_position).angle()


func _advance() -> void:
	var p := _hero()
	if p == null or _t < answer.rule.lasso_at:
		return
	var tail := _loop_at(p)
	var head := _hand()
	if answer.latched:
		if _caught < 0.0:
			_caught = _t
			_taut = 0.3
		head = head.lerp(_exit(), smoothstep(0.0, 1.0, (_t - _caught) / 0.22))
	if rope == null:
		rope = DragRope.make(head, tail, JOINTS)
	var speed := p.velocity.length()
	_taut = maxf(_taut - STEP, 0.0)
	var want := 1.0 if _taut > 0.0 or p.is_dashing() else (1.10 if speed > 120.0 else 1.16)  # 내닫기·채일 때 팽팽, 달리면 끌림
	_slack = move_toward(_slack, want, STEP * (1.6 if want < _slack else 0.35))
	if _end < 0.0:
		rope.set_length(head.distance_to(tail) * _slack)
	if _taut > 0.0:
		var across := (tail - head).orthogonal().normalized()
		for i in range(3, JOINTS - 3):
			rope.push(i, across * 2.6 * _taut * (1.0 if roundi(_t * 60.0) % 4 < 2 else -1.0))
	var ground := p.global_position + Vector2(0, 2)
	rope.drag(STEP, head, tail, feet() + Vector2(0, 2), ground, 0.35)
	if answer.latched and _end < 0.0 and speed > 120.0 and _t - last_dust > 0.055 and not rope.touching.is_empty():
		last_dust = _t
		_puff(rope.points[rope.touching[VfxRng.range_i(0, rope.touching.size() - 1)]], 46.0, 0.55)


## 올가미 고리의 가운데: 머리 위에서 돌다가 허리로.
func _loop_at(p: Player) -> Vector2:
	var waist := p.global_position + WAIST
	if answer.latched:
		return waist
	var u := clampf((_t - answer.rule.lasso_at) / maxf(answer.rule.lasso_flight, 0.01), 0.0, 1.0)
	return _hand().lerp(waist, ease(u, 0.6)) - Vector2(0, sin(u * PI) * 60.0)


func _puff(at: Vector2, px: float, life: float) -> void:
	_puffs.append({"at": at, "px": px, "life": life, "t": 0.0})


func _burst(at: Vector2, n: int, wide: float) -> void:
	for i in n:
		_puff(at + Vector2(lerpf(-wide, wide, (i + 0.5) / n), 6.0 * sin(i * 2.3)), 44.0 + 16.0 * absf(sin(i * 1.7)), 0.55)


## 몸 뒤: 바닥 그림자 · 흙먼지 · 고리 뒤쪽 반 · (영웅이 대장 뒤에 있으면) 밧줄.
func _draw() -> void:
	var s: RopeStrand = _strand[0]
	s.clear()
	if is_instance_valid(boss):
		for d in _puffs:
			var k := float(d["t"]) / float(d["life"])
			s.puff(d["at"] - Vector2(0, 14.0 * k), float(d["px"]) * (0.5 + 0.9 * ease(k, 0.5)), Color(DUST, DUST.a * (1.0 - k)))
		_ropes(s, false)
	s.flush(self)


func _draw_front() -> void:
	var s: RopeStrand = _strand[1]
	s.clear()
	if is_instance_valid(boss):
		_ropes(s, true)
	s.flush(_front)


func _ropes(s: RopeStrand, front: bool) -> void:
	var p := _hero()
	if p == null:
		return
	var gone := clampf((_t - _end) / LET_GO, 0.0, 1.0) if _end >= 0.0 else 0.0
	var tint := Color(1, 1, 1, 1.0 - gone * gone)
	if not answer.latched and _end < 0.0:  # 던지기 앞·날아오는 올가미
		if front:
			_flying(s, p)
		return
	if not front and rope and _end < 0.0:  # 그림자는 두 끝 발밑을 잇는 땅에
		var under := PackedVector2Array()
		for i in rope.points.size():
			var u := float(i) / (rope.points.size() - 1)
			under.append(Vector2(rope.points[i].x + 5.0, maxf(rope.points[i].y, lerpf(feet().y, p.global_position.y, u)) + 5.0))
		s.line(under, WIDE * 0.8, Color(0, 0, 0, 0.3))
	if rope and gone < 1.0 and front == (p.global_position.y >= boss.global_position.y):
		s.line(rope.points, WIDE, tint)
	_wraps(s, front)
	if _end < 0.0:
		s.line(_ring(p.global_position + WAIST, Vector2(25, 9), 0.0, 0.0 if front else PI, PI), WIDE * 0.85, tint)


## 감긴 겹들 + 지금 감기는 도막. 몸 앞(아래쪽 반)과 뒤를 나눠 그린다.
func _wraps(s: RopeStrand, front: bool) -> void:
	var tint := Color.WHITE if front else Color(0.72, 0.68, 0.64)
	var open := 1.0
	if _end >= 0.0 and not _tight:
		tint.a = clampf(1.0 - (_t - _end) / LET_GO, 0.0, 1.0)
		open = 2.0 - tint.a
	elif _loose >= 0.0:  # 터져 풀림
		var k := clampf((_t - _loose) / 0.4, 0.0, 1.0)
		tint.a = 1.0 - k * k
		open = 1.0 + 1.3 * ease(k, 0.4)
	for n in _coils.size():
		var u := clampf((_t - _coils[n]) / SNAP, 0.0, 1.0) - 1.0
		var tight := 1.0 + 2.7 * u * u * u + 1.7 * u * u  # 살짝 지나쳤다 조임
		var half := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0 + (0.0 if front else PI)
			half.append(leg(a, n + 0.10 * cos(a), open * lerpf(1.9, 1.0, tight)))
		s.line(half, WIDE, tint, n * 7.0)
	if _end >= 0.0 or _coils.size() >= 3:
		return
	var third := deg_to_rad(answer.rule.wrap_deg) / 3.0
	var done := signf(answer.turned) * third * floorf(absf(answer.turned) / third + 0.0001)
	var run := PackedVector2Array()
	for i in 11:
		var a := answer.start_angle + lerpf(done, answer.turned, i / 10.0)
		if (sin(a) >= 0.0) == front:
			run.append(leg(a, _coils.size() + 0.4 * i / 10.0))
		elif run.size() > 1:
			break
	s.line(run, WIDE, tint)


## 머리 위에서 한 바퀴 돌다 날아가는 올가미: 줄과 고리.
func _flying(s: RopeStrand, p: Player) -> void:
	var at := _loop_at(p)
	var u := clampf((_t - answer.rule.lasso_at) / maxf(answer.rule.lasso_flight, 0.01), 0.0, 1.0)
	if _t < answer.rule.lasso_at:
		at = _hand() + Vector2(cos(_t * 20.0) * 46.0, sin(_t * 20.0) * 16.0 - 14.0)
		s.line(PackedVector2Array([_hand() + Vector2(0, 26), at.lerp(_hand(), 0.5) + Vector2(0, 8), at]), WIDE * 0.85, Color.WHITE)
	elif rope:
		s.line(rope.points, WIDE, Color.WHITE)
	s.line(_ring(at, Vector2(58, 22).lerp(Vector2(34, 12), u), _t * 3.0 * (1.0 - u), 0.0, TAU), WIDE * 0.85, Color.WHITE)


static func _ring(at: Vector2, r: Vector2, turn: float, from: float, span: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := 12 if span < TAU else 22
	for i in n + 1:
		out.append(at + (Vector2.from_angle(from + span * i / n) * r).rotated(turn))
	return out
