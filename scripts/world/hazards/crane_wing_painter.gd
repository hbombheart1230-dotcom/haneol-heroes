extends "res://scripts/world/hazards/ally_ship_painter.gd"
## 학익진 판옥선과 포 (33, AllyShowData.wing): 배들이 아래에서 노 저어 들어와 넓은 V로 선다.
## 포는 왼 날개 끝 배부터 오른 날개 끝 배까지 한 척씩 (양옆 졸병), 마지막에 모든 배가 한꺼번에 (가운데). 닿는 때는 판정(SetPieceSweep)과 같다.
## 흰 포연과 배는 몸 층(적·영웅 아래), 포구 불·포탄은 위 층.

## 포연 크기·비킴을 배마다 다르게 (고른 줄무늬로 보이지 않게).
const UNEVEN: Array[float] = [1.0, 0.85, 1.18, 0.78, 1.1, 0.72, 1.2, 0.9]

var d: CraneWingData
var reds: SetPieceReds  # 붉은 예고에 비키기
var _wing: CraneWing
var _view := Rect2()
var _warn: float = 1.5
var _land := PackedFloat32Array()  ## 포탄이 닿는 때 (앞 절반 = 차례 포, 뒤 절반 = 일제 포)
var _to := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _ships_mesh: AllyShipMesh
var _froth: AllyWake
var _pts := PackedVector2Array()  # 포연 묶음
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _init(owner_show: AllyShow) -> void:
	super(owner_show)
	d = owner_show.data.scene as CraneWingData
	_ships_mesh = AllyShipMesh.new(owner_show.data)
	_froth = AllyWake.new(d.wake)
	reds = SetPieceReds.new(owner_show)
	_wing = CraneWing.new(owner_show, d)
	_wing.reds = reds
	owner_show.add_child(_wing)


## 예고 시작: 배마다 쏠 자리와 닿는 때.
func begin() -> void:
	_froth.reset()
	reds.reset()
	_view = show._view
	_warn = show.ev.data.warn_time
	_rng.seed = 1_592
	_land.clear()
	_to.clear()
	var s := show.ev.data.sweep
	var c := d.slots.size()
	var n := c * 2
	var foes := PackedVector2Array()
	for e in show.ev.host.enemies():
		if e is Node2D and is_instance_valid(e) and _view.has_point((e as Node2D).global_position):
			foes.append((e as Node2D).global_position)
	for i in n:  # 왼쪽 3분의 1을 왼 날개가, 오른쪽 3분의 1을 오른 날개가 나눠 맡는다
		var x := s.side_part * (i + 0.5) / c if i < c else 1.0 - s.side_part * (n - i - 0.5) / c
		_land.append(s.land_u(Vector2(x, 0.5) * _view.size, _view.size))
		_to.append(_aim(foes, x, s.side_part / c * 0.5))
	for i in n:
		_land.append(0.0)
		_to.append(_aim(foes, lerpf(s.side_part, 1.0 - s.side_part, (i + 0.5) / n), 0.05))
	_wing.pillars.clear()
	for j in n * 2:
		_wing.pillars.append([_to[j], _land[j], d.pillar_size.x if j < n else d.pillar_size.y * UNEVEN[j % UNEVEN.size()]])


## 화면 폭 몫 x 언저리에 선 적의 자리, 없으면 그 세로줄의 싸움터 높이.
func _aim(foes: PackedVector2Array, x: float, half: float) -> Vector2:
	var at := _view.position.x + _view.size.x * x
	var near := PackedVector2Array()
	for f in foes:
		if absf(f.x - at) <= half * _view.size.x:
			near.append(f)
	if near.is_empty():
		return Vector2(at, _view.get_center().y + _view.size.y * _rng.randf_range(-0.28, 0.1))
	return near[_rng.randi_range(0, near.size() - 1)]


func _ship(n: int, u: float) -> Vector2:
	return _view.get_center() + CraneWingPlan.ship_at(d, n, u, _warn, _view.size)


func _size(i: int) -> Vector2:
	var r := show.data.body_region.size
	return Vector2(1.0, r.y / r.x) * d.ship_width * d.ship_scale[i] * _view.size.x


## 배 i의 포구 자리 (쏜 때의 배 자리에 남는다).
func _gun(i: int, launch: float) -> Vector2:
	var side := float(CraneWingPlan.ship_of(d, i).y)
	var size := _size(i)
	return _ship(i, launch) + Vector2(-side * size.x * 0.2, size.y * 0.12)


func paint(part: int) -> void:
	reds.look()
	if part != AllyShow.Part.FIRE:
		_view = show.view_now()
		_ships()
	if part != AllyShow.Part.FIRE:
		_guns(true)
	if part != AllyShow.Part.HULL:
		_guns(false)


## 물에 비친 어둠 → 포연 → 배 (포연이 배를 가리지 않아 날개 꼴이 또렷하다). 배 여덟 척은 그리기 한 번 (AllyShipMesh).
func _ships() -> void:
	var a := show.data
	var u := show.u
	var n := d.slots.size() * 2
	var alpha := 1.0 - smoothstep(lerpf(d.ship_leave.x, d.ship_leave.y, 0.35), d.ship_leave.y, u)
	_froth.open(_view.size.x)
	for i in n if alpha > 0.0 else 0:
		var foot := Vector2(0, _size(i).y * 0.3)
		var l := CraneWingPlan.leg(d, i)
		_froth.track(func(t: float) -> Vector2: return _ship(i, t) + foot, l.x - _warn, l.x + l.y - _warn, u, i + 1.0, d.ship_scale[i] * d.ship_width / AllyWake.REF, alpha)
	show.stamps += _froth.flush(show._cv)
	_ships_mesh.open()
	for k in n if alpha > 0.0 else 0:  # 끝 배(위)부터: 아래 배가 앞에 온다
		var i := (k / 2) if k % 2 == 0 else n - 1 - k / 2
		var side := float(CraneWingPlan.ship_of(d, i).y)
		var size := _size(i)
		var kick := 0.0
		for l: float in [_land[i] - d.flight, _land[i + n] - d.flight]:
			if u >= l:
				kick = maxf(kick, 1.0 - (u - l) / maxf(d.recoil.y, 0.01))
		var wave := (u * (1.3 - 0.3 * d.ship_scale[i]) + i * 0.37) * TAU * a.bob.y  # 큰 배는 느리게 출렁인다
		var at := _ship(i, u) + Vector2(side * d.recoil.x * kick, sin(wave) * a.bob.x)
		var ang := side * deg_to_rad(d.tilt_deg + d.ship_lean[i] + a.recoil_tilt * kick) + cos(wave) * deg_to_rad(a.rock_tilt)
		show._stamp(a.body_region, at + Vector2(0, size.y * 0.5), PI, size * Vector2(0.95, 0.42), Color(d.mirror, d.mirror.a * alpha), side < 0.0)
		_ships_mesh.add(at, ang, size, side, u, i, d.sail_sway, a.look.band_hz * (1.25 - 0.25 * d.ship_scale[i]), alpha)
	_smokes()
	show.stamps += _ships_mesh.flush(show._cv)


## 흰 포연: 쏜 배 옆구리에서 과녁 쪽으로 두 덩이가 부풀며 밀려 나가고, 아래쪽부터 풀려 smoke_life 안에 걷힌다. 온 포연이 그리기 한 번.
func _smokes() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
	var n := d.slots.size() * 2
	for j in n * 2:
		var i := j % n
		var late := 0.03 * (i * 5 % 4) if j >= n else 0.0
		var age := show.u - (_land[j] - d.flight) - late
		if age < 0.0 or age > d.smoke_life:
			continue
		var side := float(CraneWingPlan.ship_of(d, i).y)
		var q := UNEVEN[(i * 3 + j / n) % UNEVEN.size()] * (d.volley_scale if j >= n else 1.0)
		var from := _gun(i, _land[j] - d.flight)
		var push := 1.0 - pow(1.0 - minf(age / 0.35, 1.0), 2.0)
		_cloud(from + Vector2(-side * (18.0 + 40.0 * push * q), -10.0 - 16.0 * push), d.smoke_size * q, age, float(j))
		_cloud(from + Vector2(-side * (62.0 + 72.0 * push * q), -24.0 - 30.0 * push), d.smoke_size * 0.62 * q, age - 0.05, float(j + 5))
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), show.data.atlas.get_rid())
		show.stamps += 1


func _cloud(at: Vector2, size: float, age: float, seed: float) -> void:
	if age < 0.0:
		return
	var a := show.data
	var t := age / d.smoke_life
	var s := size * (0.55 + 0.45 * (1.0 - pow(1.0 - minf(t * 3.0, 1.0), 2.0)) + 0.25 * t)
	var c := Color(d.smoke_color, d.smoke_color.a * pow(maxf(1.0 - t, 0.0), 1.2))
	_puff(a.puff_region, at, seed * AllyShow.GOLDEN, s, c, t)
	_puff(a.shot_region, at - Vector2(0, s * 0.03), seed * 1.3, s * 0.72, c, t)  # 먹빛 속을 흰 덩이로


## 포연 한 덩이: 화면 아래쪽 모서리가 먼저 풀린다.
func _puff(region: Rect2, at: Vector2, ang: float, s: float, c: Color, t: float) -> void:
	var o := _pts.size()
	var tex := show.data.atlas.get_size()
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var off := (q * s).rotated(ang)
		var low := clampf(off.y / s + 0.5, 0.0, 1.0)  # 0 위 ~ 1 아래
		_pts.append(at + off)
		_uvs.append((region.position + (q + Vector2(0.5, 0.5)) * region.size) / tex)
		_cols.append(Color(c, c.a * (1.0 - low * smoothstep(0.0, 0.55, t))))
	for k: int in [0, 1, 2, 0, 2, 3]:
		_idx.append(o + k)


## 포구: 먹 연기 → 붓 불꽃 → 포탄 (같은 그림끼리 이어 그려 묶이게).
## low = 몸 아래 층: 영웅·적장 둘레나 붉은 예고 위의 포구 불·연기, 필살 예고 동안은 포탄까지 모두.
func _guns(low: bool) -> void:
	if reds.big and not low:
		return
	var bodies := reds.leads()
	var n := d.slots.size() * 2
	for pass_no in 3:
		for j in n * 2:
			var launch := _land[j] - d.flight
			var age := show.u - launch
			if age < 0.0 or age > 1.0:
				continue
			var from := _gun(j % n, launch)
			var under := reds.big or (pass_no < 2 and (SetPieceReds.near_lead(from, bodies, d.hero_clear, d.hero_clear) or reds.on_red(from, d.hero_clear)))
			if under != low:
				continue
			var big := d.volley_scale if j >= n else 1.0
			match pass_no:
				0:
					_soot(from, (_to[j] - from).normalized(), age, j, big)
				1:
					_flame(from, (_to[j] - from).normalized(), age, j, big)
				_:
					_shell(from, _to[j], age)


## 짧은 붓 불꽃: 확 뻗었다가 가늘어지며 꺼진다. 쏠 때마다 길이·굵기·위아래가 다르다.
func _flame(at: Vector2, dir: Vector2, age: float, j: int, big: float) -> void:
	if age >= d.flame_life:
		return
	var t := age / d.flame_life
	var q := UNEVEN[(j * 3 + 1) % UNEVEN.size()] * big
	var size := d.flame_size * q * Vector2(0.45 + 0.75 * minf(t * 3.0, 1.0), (0.7 + 0.5 * minf(t * 5.0, 1.0)) * (1.0 - 0.55 * t))
	show._cv.draw_set_transform(at, dir.angle() + (UNEVEN[j % UNEVEN.size()] - 0.95) * 0.5, Vector2(1.0, -1.0 if j % 2 == 0 else 1.0))
	show._cv.draw_texture_rect(d.flame_tex, Rect2(Vector2(-size.x * 0.12, -size.y * 0.5), size), false, Color(1, 1, 1, 1.0 - t * t))
	show._cv.draw_set_transform(Vector2.ZERO)
	show.stamps += 1


func _soot(at: Vector2, dir: Vector2, age: float, j: int, big: float) -> void:
	var t := (age - 0.05) / d.soot.z
	if t <= 0.0 or t >= 1.0:
		return
	var s := lerpf(d.soot.x, d.soot.y, 1.0 - pow(1.0 - t, 2.0)) * UNEVEN[(j * 5) % UNEVEN.size()] * big
	show._stamp(show.data.puff_region, at + dir * (16.0 + 34.0 * t) - Vector2(0, 26.0 * t), j * AllyShow.GOLDEN, Vector2(s, s * 0.85), Color(d.soot_color, d.soot_color.a * (1.0 - t)), false)


## 포탄: age초 전에 from을 떠나 flight초 뒤 to에 닿는다 (나는 동안만).
func _shell(from: Vector2, to: Vector2, age: float) -> void:
	var p := age / maxf(d.flight, 0.01)
	if p >= 1.0:
		return
	var a := show.data
	var dir := AllyShowPlan.arc_dir(from, to, p, a.arc_height * d.arc)
	var at := AllyShowPlan.arc_point(from, to, p, a.arc_height * d.arc)
	show._stamp(a.trail_region, at - dir * a.trail_length * 0.5, dir.angle(), Vector2(a.trail_length, a.trail_width), a.trail_color, false)
	show._stamp(a.shot_region, at, dir.angle(), a.shot_size, a.shot_color, false)
