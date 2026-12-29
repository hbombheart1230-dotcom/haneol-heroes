extends SetPiecePainter
## 번지는 불 (33 → 35, FireSpreadData): 오른쪽에서 뱃머리 셋이 밀고 들어와 (AllyBows) 배마다 불화살을 쏘고, 불꽃이 갈래의 획이 닿는 때에 하나씩 붙어 큰 타에 한꺼번에 솟았다 저마다 꺼진다.
## 배·탄 자국은 몸 아래, 불화살은 위. 불꽃은 AllyBlaze 두 겹 (영웅·적장 둘레는 몸 아래, 나머지는 적 위).

var d: FireSpreadData
var bows: AllyBows
var _low: AllyBlaze
var _high: AllyBlaze
var _size := Vector2.ZERO
var _o := Vector2.ZERO
## 불꽃 [자리(화면 몫 px, 왼쪽 위 기준), 붙는 때, 반지름, 색, 위상, 꺼지는 때].
var _flames: Array = []
## 불화살 [쏜 포 (AllyBows.shots), 닿는 자리(px), 닿는 때, 나는 시간, 과녁이 박히는 번호(pin)].
var _arrows: Array = []
## 그을음 [가운데(px), 길이 벡터, 폭, 생기는 때].
var _soot: Array = []
## 불꽃마다 영웅·적장 둘레라 낮아진 키(몫).
var _low_k := PackedFloat32Array()
var _was_u := 0.0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as FireSpreadData
	bows = AllyBows.new(show, d.bows, reds)
	_low = AllyBlaze.new(show, 0)
	_high = AllyBlaze.new(show, show.z_index)
	for b: AllyBlaze in [_low, _high]:
		show.add_child(b)
	show.move_child.call_deferred(_low, -1)  # 배 층(Hull)이 붙은 뒤에: 같은 z라 나중이 위 — 탄 자국·배에 덮이지 않게


func begin() -> void:
	super()
	bows.reset(view(), warn())
	_size = view().size
	_flames.clear()
	_arrows.clear()
	_soot.clear()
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
			var leave := rng.randf_range(d.flame_leave.x, d.flame_leave.y)
			var phase := rng.randf() * TAU * 5.0
			if bows.covers(view().position + at):
				continue
			_flames.append([at, sweep().land_u(at, _size), big, d.flame_colors[(i + b) % d.flame_colors.size()], phase, leave])
		for i in d.char_bits:
			var t := (i + rng.randf_range(0.15, 0.85)) / d.char_bits
			var way := (s.at(minf(t + 0.03, 1.0), _size) - s.at(maxf(t - 0.03, 0.0), _size)).normalized().rotated(rng.randf_range(-0.5, 0.5))
			_soot.append([s.at(t, _size) + way.orthogonal() * rng.randf_range(-0.07, 0.07) * _size.x, way * d.char_size.x * _size.x * rng.randf_range(0.5, 1.1),
				d.char_size.y * _size.x * rng.randf_range(0.6, 1.3), lerpf(s.from_u, s.to_u, t) + 0.05])
		for i in d.arrows:
			var t := float(i) / d.arrows
			var at := s.at(t, _size) + Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02)) * _size.x
			var ship := (b + i) % d.bows.count()
			var land := lerpf(s.from_u, s.to_u, t) - (0.0 if i == 0 else 0.06)
			var launch := maxf(land - rng.randf_range(d.arrow_flight.x, d.arrow_flight.y), d.bows.late[ship] + d.bows.push_time - warn())  # 배가 서기 전에는 쏘지 않는다
			bows.shots.append([ship, i, launch, view().position + at, d.shot_scale])
			_arrows.append([bows.shots.back(), at, land, land - launch, 10_000 + _arrows.size()])
	_flames.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)  # 아래쪽 불이 앞에
	_low_k.resize(_flames.size())
	_low_k.fill(1.0)
	_was_u = -warn()


func paint(part: int) -> void:
	var v := view()
	_o = v.position
	_size = v.size
	bows.follow(v)
	reds.look()
	if part != AllyShow.Part.FIRE:
		_char()
		bows.ships()
		bows.ground()
		bows.smokes()
		bows.guns(true)
		_burn()
	if part != AllyShow.Part.HULL:
		bows.guns(false)
	if reds.tops(part):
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
	reds.look()
	for n in _flames.size():
		var f: Array = _flames[n]
		var k := flame_now(f, u)
		if k <= 0.02:
			continue
		var at: Vector2 = pin(n) + f[0]
		var by := near_lead(at, bodies, d.hero_clear, f[2] * 2.0)
		var on_ship := u < d.bows.leave.x and bows.covers(at)  # 영웅이 달려 화면이 움직이면 우리 배에 닿은 불은 사그라든다
		_low_k[n] = move_toward(_low_k[n], 0.0 if on_ship else (d.by_lead if by else 1.0), step)
		var red := reds.squat(n, at, f[2] * 2.0)
		var under := by or reds.is_low(n)
		var to := _low if under else _high
		to.list.append([at, f[2] * (minf(k, 1.0) if under else k) * minf(_low_k[n], red), f[3], f[4]])
	for s: Array in _arrows:  # 화살촉에 붙은 불
		var p: float = (u - s[2] + s[3]) / s[3]
		if p > 0.0 and p < 1.0:
			(_low if reds.big else _high).list.append([_tip(s, p), d.tip_fire, d.flame_colors[0], s[2] * 9.0])
	show.stamps += _low.list.size() + _high.list.size()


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


## 불화살 s의 촉이 나는 몫 p에 있는 자리.
func _tip(s: Array, p: float) -> Vector2:
	return AllyShowPlan.arc_point(_from(s), pin(s[4]) + s[1], p, d.arrow_arc)


func _from(s: Array) -> Vector2:
	return bows.muzzle(s[0], s[0][2])


func _shots() -> void:
	var u: float = show.u
	var a: AllyShowData = show.data
	for s: Array in _arrows:
		var p: float = (u - s[2] + s[3]) / s[3]
		if p <= 0.0 or p >= 1.0:
			continue
		var dir := AllyShowPlan.arc_dir(_from(s), pin(s[4]) + s[1], p, d.arrow_arc)
		show._stamp(a.shot_region, _tip(s, p) - dir * d.arrow_size.x * 0.5, dir.angle(), d.arrow_size, a.shot_color, false)  # 촉이 닿게
