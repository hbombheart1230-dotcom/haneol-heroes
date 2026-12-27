extends "res://scripts/world/hazards/ally_ship_painter.gd"
## 학익진 판옥선과 포 (33, AllyShowData.wing): 배들이 아래에서 노 저어 들어와 넓은 V로 선다.
## 포는 왼 날개 끝 배부터 오른 날개 끝 배까지 한 척씩 (양옆 졸병), 마지막에 모든 배가 한꺼번에 (가운데). 닿는 때는 판정(SetPieceSweep)과 같다.
## 흰 포연과 배는 몸 층(적·영웅 아래), 포구 불·포탄은 위 층.

## 포연 크기·비킴을 배마다 다르게 (고른 줄무늬로 보이지 않게).
const UNEVEN: Array[float] = [1.0, 0.85, 1.18, 0.78, 1.1, 0.72, 1.2, 0.9]
## 배 그물의 가로 칸 수, 세로 줄 (배 높이 몫), 돛이 갑판에 닿는 높이.
const COLS := 10
const ROWS: Array[float] = [0.0, 0.2, 0.4, 0.56, 0.69, 0.8, 0.9, 1.0]
const SAIL_FOOT := 0.56

var d: CraneWingData
var _wing: CraneWing
var _view := Rect2()
var _warn: float = 1.5
var _land := PackedFloat32Array()  ## 포탄이 닿는 때 (앞 절반 = 차례 포, 뒤 절반 = 일제 포)
var _to := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


func _init(owner_show: AllyShow) -> void:
	super(owner_show)
	d = owner_show.data.scene as CraneWingData
	_wing = CraneWing.new(owner_show, d)
	owner_show.add_child(_wing)


## 예고 시작: 배마다 쏠 자리와 닿는 때.
func begin() -> void:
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
	if part != AllyShow.Part.FIRE:
		_view = show.view_now()
		_ships()
	if part != AllyShow.Part.HULL:
		_guns()


## 물에 비친 어둠 → 포연 → 배 (포연이 배를 가리지 않아 날개 꼴이 또렷하다). 배 여덟 척은 그리기 한 번 (_mesh).
func _ships() -> void:
	var a := show.data
	var u := show.u
	var n := d.slots.size() * 2
	var alpha := 1.0 - smoothstep(lerpf(d.ship_leave.x, d.ship_leave.y, 0.35), d.ship_leave.y, u)
	_pts.clear()
	_uvs.clear()
	_idx.clear()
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
		_mesh(Transform2D(ang, Vector2(-1.0 if side > 0.0 else 1.0, 1.0), 0.0, at), size, i)
	_smokes()
	if _idx.is_empty():
		return
	var cols := PackedColorArray()
	cols.resize(_pts.size())
	cols.fill(Color(a.body_color, a.body_color.a * alpha))
	RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), _idx, _pts, cols, _uvs, PackedInt32Array(), PackedFloat32Array(), a.atlas.get_rid())
	show.stamps += n


## 배 한 척의 그물: 돛은 위로 갈수록 바람에 쏠리고(배마다 다른 때), 노는 아래 띠에서 앞뒤로 젓는다. 갑판은 그대로.
func _mesh(xf: Transform2D, size: Vector2, i: int) -> void:
	var a := show.data
	var look := a.look
	var sheet := Vector2(a.atlas.get_size())
	var row := (show.u * (1.25 - 0.25 * d.ship_scale[i]) + i * 0.37) * TAU * look.band_hz
	var wind := (show.u + i * 0.61) * TAU * d.sail_sway.y
	var oar := look.band_shear * size.y * (look.band.y - look.band.x)
	for r in ROWS.size():
		var y := ROWS[r]
		for c in COLS + 1:
			var x := float(c) / COLS
			var dx := size.y * d.sail_sway.x * maxf(1.0 - y / SAIL_FOOT, 0.0) * (sin(wind + x * 4.0) + 0.6 * sin(i * 2.1))
			if y > look.band.x:
				dx += oar * (y - look.band.x) / (look.band.y - look.band.x) * sin(row) * (1.0 - smoothstep(0.5, 0.62, x))
			_pts.append(xf * Vector2((x - 0.5) * size.x + dx, (y - 0.5) * size.y))
			_uvs.append((a.body_region.position + Vector2(x, y) * a.body_region.size) / sheet)
			if r > 0 and c > 0:
				var o := _pts.size() - 1
				_idx.append_array([o, o - 1, o - COLS - 1, o - 1, o - COLS - 2, o - COLS - 1])


## 흰 포연: 쏜 배 옆구리에서 과녁 쪽으로 두 덩이가 부풀며 밀려 나가고 smoke_life 안에 걷힌다.
func _smokes() -> void:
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


func _cloud(at: Vector2, size: float, age: float, seed: float) -> void:
	if age < 0.0:
		return
	var a := show.data
	var t := age / d.smoke_life
	var s := size * (0.55 + 0.45 * (1.0 - pow(1.0 - minf(t * 3.0, 1.0), 2.0)) + 0.25 * t)
	var c := Color(d.smoke_color, d.smoke_color.a * pow(maxf(1.0 - t, 0.0), 1.2))
	show._stamp(a.puff_region, at, seed * AllyShow.GOLDEN, Vector2(s, s), c, false)
	show._stamp(a.shot_region, at - Vector2(0, s * 0.03), seed * 1.3, Vector2(s, s) * 0.72, c, false)  # 먹빛 속을 흰 덩이로


func _guns() -> void:
	var n := d.slots.size() * 2
	for j in n * 2:
		var launch := _land[j] - d.flight
		var age := show.u - launch
		if age < 0.0 or age > 1.0:
			continue
		var from := _gun(j % n, launch)
		_shell(from, _to[j], age)
		_flash(from, (_to[j] - from).normalized(), age, float(j))
		if j >= n:  # 일제 포: 불을 한 번 더 크게
			_flash(from, Vector2(-float(CraneWingPlan.ship_of(d, j % n).y), -0.15).normalized(), age, float(j + 3))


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
