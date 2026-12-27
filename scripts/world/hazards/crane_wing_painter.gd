extends "res://scripts/world/hazards/ally_ship_painter.gd"
## 학익진 판옥선과 포 (33, AllyShowData.wing): 배들이 아래에서 노 저어 들어와 넓은 V로 선다.
## 포는 왼 날개 끝 배부터 오른 날개 끝 배까지 한 척씩 (양옆 졸병), 마지막에 모든 배가 한꺼번에 (가운데). 닿는 때는 판정(SetPieceSweep)과 같다.
## 배와 흰 포연은 몸 층(적·영웅 아래), 포구 불·포탄은 위 층.

## 포연 크기·비킴을 배마다 다르게 (고른 줄무늬로 보이지 않게).
const UNEVEN: Array[float] = [1.0, 0.85, 1.18, 0.78, 1.1, 0.72, 1.2, 0.9]

var d: CraneWingData
var _wing: CraneWing
var _view := Rect2()
var _warn: float = 1.5
var _land := PackedFloat32Array()  ## 포탄이 닿는 때 (앞 절반 = 차례 포, 뒤 절반 = 일제 포)
var _to := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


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
	var w := CraneWingPlan.ship_of(d, n)
	return _view.get_center() + CraneWingPlan.ship_at(d, w.x, w.y, u, _warn, _view.size)


func _size() -> Vector2:
	var r := show.data.body_region.size
	return Vector2(1.0, r.y / r.x) * d.ship_width * _view.size.x


## 배 i의 포구 자리 (쏜 때의 배 자리에 남는다).
func _gun(i: int, launch: float) -> Vector2:
	var side := float(CraneWingPlan.ship_of(d, i).y)
	return _ship(i, launch) + Vector2(-side * _size().x * 0.2, _size().y * 0.12)


func paint(part: int) -> void:
	if part != AllyShow.Part.FIRE:
		_view = show.view_now()
		_ships()
		_smokes()
	if part != AllyShow.Part.HULL:
		_guns()


func _ships() -> void:
	var a := show.data
	var u := show.u
	var n := d.slots.size() * 2
	var size := _size()
	var alpha := 1.0 - smoothstep(lerpf(d.ship_leave.x, d.ship_leave.y, 0.35), d.ship_leave.y, u)
	if alpha <= 0.0:
		return
	for k in n:  # 끝 배(위)부터: 아래 배가 앞에 온다
		var i := (k / 2) if k % 2 == 0 else n - 1 - k / 2
		var side := float(CraneWingPlan.ship_of(d, i).y)
		var kick := 0.0
		for l: float in [_land[i] - d.flight, _land[i + n] - d.flight]:
			if u >= l:
				kick = maxf(kick, 1.0 - (u - l) / maxf(d.recoil.y, 0.01))
		var wave := (u + i * 0.37) * TAU * a.bob.y
		var at := _ship(i, u) + Vector2(side * d.recoil.x * kick, sin(wave) * a.bob.x)
		var ang := side * deg_to_rad(d.tilt_deg + a.recoil_tilt * kick) + cos(wave) * deg_to_rad(a.rock_tilt)
		show._stamp(a.body_region, at + Vector2(0, size.y * 0.5), PI, size * Vector2(0.95, 0.42), Color(d.mirror, d.mirror.a * alpha), side < 0.0)
		_rowing(at, ang, size, Color(a.body_color, a.body_color.a * alpha), side > 0.0, i)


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
