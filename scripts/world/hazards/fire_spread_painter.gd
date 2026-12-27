extends SetPiecePainter
## 번지는 불 (33, FireSpreadData): 배마다 불화살을 쏘고, 불꽃이 갈래의 획이 닿는 때에 하나씩 붙어 큰 타에 한꺼번에 솟았다 저마다 꺼진다.
## 배·탄 자국은 몸 아래, 불화살은 위. 불꽃은 AllyBlaze 두 겹 (영웅·적장 둘레는 몸 아래, 나머지는 적 위).

var d: FireSpreadData
var _ship: AllyShipMesh
var _wake: AllyWake
var _low: AllyBlaze
var _high: AllyBlaze
var _size := Vector2.ZERO
var _o := Vector2.ZERO
## 불꽃 [자리(화면 몫 px, 왼쪽 위 기준), 붙는 때, 반지름, 색, 위상, 꺼지는 때, 낮출 키(몫)].
var _flames: Array = []
## 불화살 [배, 닿는 자리(px), 닿는 때, 나는 시간, 과녁이 박히는 번호(pin)].
var _arrows: Array = []
## 그을음 [가운데(px), 길이 벡터, 폭, 생기는 때].
var _soot: Array = []
## 지금 바닥 예고를 띄운 적들의 공격, 불꽃마다 낮아진 키(몫).
var _reds: Array[EnemyAttack] = []
var _low_k := PackedFloat32Array()
var _turn := 0
var _was_u := 0.0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as FireSpreadData
	_ship = AllyShipMesh.new(show.data)
	_wake = AllyWake.new(d.wake)
	_low = AllyBlaze.new(show, 0)
	_high = AllyBlaze.new(show, show.z_index)
	for b: AllyBlaze in [_low, _high]:
		show.add_child(b)
	show.move_child.call_deferred(_low, -1)  # 배 층(Hull)이 붙은 뒤에: 같은 z라 나중이 위 — 탄 자국·배에 덮이지 않게


func begin() -> void:
	super()
	_wake.reset()
	_size = view().size
	_flames.clear()
	_arrows.clear()
	_soot.clear()
	_reds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1_598
	var strokes := sweep().strokes
	for b in strokes.size():
		var s := strokes[b]
		for i in d.flames:
			var t := (i + rng.randf_range(0.0, 0.9)) / d.flames
			var way := (s.at(minf(t + 0.03, 1.0), _size) - s.at(maxf(t - 0.03, 0.0), _size)).normalized()
			var side := rng.randf_range(-1.0, 1.0)
			var at := s.at(t, _size) + way.orthogonal() * side * d.flame_side * _size.x * (0.35 + 0.65 * t)
			var big := lerpf(d.flame_size.y, d.flame_size.x, absf(side) * 0.6 + rng.randf() * 0.4)
			_flames.append([at, sweep().land_u(at, _size), big, d.flame_colors[(i + b) % d.flame_colors.size()], rng.randf() * TAU * 5.0,
				rng.randf_range(d.flame_leave.x, d.flame_leave.y), 1.0])
		for i in d.char_bits:
			var t := (i + rng.randf_range(0.15, 0.85)) / d.char_bits
			var way := (s.at(minf(t + 0.03, 1.0), _size) - s.at(maxf(t - 0.03, 0.0), _size)).normalized().rotated(rng.randf_range(-0.5, 0.5))
			_soot.append([s.at(t, _size) + way.orthogonal() * rng.randf_range(-0.07, 0.07) * _size.x, way * d.char_size.x * _size.x * rng.randf_range(0.5, 1.1),
				d.char_size.y * _size.x * rng.randf_range(0.6, 1.3), lerpf(s.from_u, s.to_u, t) + 0.05])
		for i in d.arrows:
			var t := float(i) / d.arrows
			var at := s.at(t, _size) + Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02)) * _size.x
			_arrows.append([(b + i) % d.ship_at.size(), at, lerpf(s.from_u, s.to_u, t) - (0.0 if i == 0 else 0.06), rng.randf_range(d.arrow_flight.x, d.arrow_flight.y), 10_000 + _arrows.size()])
	_flames.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)  # 아래쪽 불이 앞에
	_low_k.resize(_flames.size())
	_low_k.fill(1.0)
	_was_u = -warn()


func paint(part: int) -> void:
	var v := view()
	_o = v.position
	_size = v.size
	if part != AllyShow.Part.FIRE:
		_char()
		_ships()
		_burn()
	if part != AllyShow.Part.HULL:
		_shots()


## 불꽃마다 지금 크기: 붙으면 넘치게 솟았다 자리 잡고, 큰 타에 한 번 더 솟고, 저마다 다른 때에 사그라든다.
func flame_now(f: Array, u: float) -> float:
	var age: float = u - f[1]
	if age < 0.0 or u > f[5] + 0.1:
		return 0.0
	var up := smoothstep(0.0, d.catch_time, age) * (1.0 + 0.35 * maxf(1.0 - absf(age - d.catch_time) / d.catch_time, 0.0))
	if u >= 0.0:
		up *= 1.0 + d.surge.x * maxf(1.0 - u / d.surge.y, 0.0)
	return up * (1.0 - smoothstep(f[5] - 0.25, f[5] + 0.1, u))


func _burn() -> void:
	var u: float = show.u
	_low.list.clear()
	_high.list.clear()
	if u == INF:
		return
	var bodies := leads()
	var step := clampf(u - _was_u, 0.0, 0.1) / 0.1
	_was_u = u
	_turn = (_turn + 1) % 4
	if _turn == 0:
		_find_reds()
	for n in _flames.size():
		var f: Array = _flames[n]
		var k := flame_now(f, u)
		if k <= 0.02:
			continue
		var at: Vector2 = pin(n) + f[0]
		var by := near_lead(at, bodies, d.hero_clear, f[2] * 2.0)
		if n % 4 == _turn:  # 넷에 하나씩 돌아가며 본다
			f[6] = d.under_red if _on_red(at, f[2] * 2.0) else (d.by_lead if by else 1.0)
		_low_k[n] = move_toward(_low_k[n], f[6], step)
		var to := _low if by or f[6] == d.under_red else _high
		to.list.append([at, f[2] * minf(k, 1.0 if f[6] < 1.0 else k) * _low_k[n], f[3], f[4]])
	for s: Array in _arrows:  # 화살촉에 붙은 불
		var p: float = (u - s[2] + s[3]) / s[3]
		if p > 0.0 and p < 1.0:
			_high.list.append([_tip(s, p), d.tip_fire, d.flame_colors[0], s[2] * 9.0])
	show.stamps += _low.list.size() + _high.list.size()


## 바닥에 붉은 예고를 띄운 공격을 모은다.
func _find_reds() -> void:
	_reds.clear()
	for e in show.ev.host.enemies():
		var en := e as Enemy
		if en and is_instance_valid(en) and en.attack and en.attack.state == EnemyAttack.State.WINDUP and not en.attack.is_shoot():
			_reds.append(en.attack)


## 발이 at인 키 tall의 불꽃이 붉은 예고에 걸치는가.
func _on_red(at: Vector2, tall: float) -> bool:
	for a in _reds:
		if a.contains(at) or a.contains(at - Vector2(0, tall)):
			return true
	return false


## 불이 지나간 자리: 길을 따라 끊어진 그을음 조각 (한 번에 그린다). 불 머리가 지난 조각만.
func _char() -> void:
	var u: float = show.u
	var alpha := 1.0 - smoothstep(d.flame_leave.x, d.flame_leave.y, u)
	if alpha <= 0.0:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for n in _soot.size():
		var bit: Array = _soot[n]
		var fresh := clampf((u - bit[3]) / 0.12, 0.0, 1.0)
		if fresh <= 0.0:
			continue
		var c: Vector2 = pin(20_000 + n) + bit[0]
		var along: Vector2 = bit[1] * fresh
		var side: Vector2 = along.orthogonal().normalized() * bit[2]
		var o := pts.size()
		for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			pts.append(c + along * q.x + side * q.y)
			uvs.append(q + Vector2(0.5, 0.5))
			cols.append(Color(d.char_color, d.char_color.a * alpha))
		for k: int in [0, 1, 2, 0, 2, 3]:
			idx.append(o + k)
	if idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), d.char_tex.get_rid())
	show.stamps += 1


## 배 i의 자리 (px, 화면 왼쪽 위 기준): 오른쪽 밖에서 들어와 서고, 큰 타 뒤 오른쪽으로 물러난다.
func ship_pos(i: int, u: float) -> Vector2:
	var t := clampf((u + warn() - d.ship_late[i]) / d.ship_time[i], 0.0, 1.0)
	var back := pow(1.0 - t, 2.2) * 0.8 + 0.9 * pow(maxf(u - d.ship_leave.x, 0.0), 1.5)
	return (d.ship_at[i] + Vector2(back, 0.0)) * _size


func _ships() -> void:
	var u: float = show.u
	var a: AllyShowData = show.data
	var alpha := 1.0 - smoothstep(lerpf(d.ship_leave.x, d.ship_leave.y, 0.4), d.ship_leave.y, u)
	if alpha <= 0.0:
		return
	_wake.open(_size.x)
	for i in d.ship_at.size():
		var foot := _o + Vector2(0, d.ship_width[i] * _size.x * 0.2)
		var from := d.ship_late[i] - warn()
		_wake.track(func(t: float) -> Vector2: return foot + ship_pos(i, t), from, from + d.ship_time[i] + 0.3, u, i + 1.0, d.ship_width[i] / AllyWake.REF, alpha)
	show.stamps += _wake.flush(show._cv)
	_ship.open()
	for i in d.ship_at.size():
		var width := d.ship_width[i] * _size.x
		var size := Vector2(width, width * a.body_region.size.y / a.body_region.size.x)
		var wave := (u * (1.2 - i * 0.13) + i * 0.41) * TAU * a.bob.y
		var at := _o + ship_pos(i, u) + Vector2(0, sin(wave) * a.bob.x)
		var ang := deg_to_rad(d.ship_lean[i]) + cos(wave) * deg_to_rad(a.rock_tilt)
		show._stamp(a.body_region, at + Vector2(0, size.y * 0.5), PI, size * Vector2(0.95, 0.42), Color(0.03, 0.06, 0.12, 0.42 * alpha), false)
		_ship.add(at, ang, size, 1.0, u, i + 0.4, d.sail_sway, d.row_hz * (1.15 - 0.1 * i), alpha)
	show.stamps += _ship.flush(show._cv)


## 불화살 s의 촉이 나는 몫 p에 있는 자리.
func _tip(s: Array, p: float) -> Vector2:
	return AllyShowPlan.arc_point(_from(s), pin(s[4]) + s[1], p, d.arrow_arc)


func _from(s: Array) -> Vector2:
	return _o + ship_pos(s[0], s[2] - s[3]) + Vector2(-0.12, -0.05) * _size.x


func _shots() -> void:
	var u: float = show.u
	var a: AllyShowData = show.data
	for s: Array in _arrows:
		var p: float = (u - s[2] + s[3]) / s[3]
		if p <= 0.0 or p >= 1.0:
			continue
		var dir := AllyShowPlan.arc_dir(_from(s), pin(s[4]) + s[1], p, d.arrow_arc)
		show._stamp(a.shot_region, _tip(s, p) - dir * d.arrow_size.x * 0.5, dir.angle(), d.arrow_size, a.shot_color, false)  # 촉이 닿게
