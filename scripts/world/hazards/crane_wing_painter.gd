extends "res://scripts/world/hazards/ally_ship_painter.gd"
## 학익진 판옥선과 포 (33, AllyShowData.wing): 배는 날개 깃 끝에 서서 날개와 함께 펴지고 오므라든다.
## 포는 왼 날개 끝 배부터 오른 날개 끝 배까지 차례로 (양옆 졸병), 마지막에 모든 배가 한꺼번에 (가운데). 닿는 때는 판정(SetPieceSweep)과 같다.

var d: CraneWingData
var _view := Rect2()
var _warn: float = 1.5
var _land := PackedFloat32Array()  ## 포탄이 닿는 때 (앞 절반 = 차례 포, 뒤 절반 = 일제 포)
var _to := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


func _init(owner_show: AllyShow) -> void:
	super(owner_show)
	d = owner_show.data.wing
	owner_show.add_child(CraneWing.new(owner_show, d))


## 예고 시작: 배마다 쏠 자리와 닿는 때.
func begin() -> void:
	_view = show._view
	_warn = show.ev.data.warn_time
	_rng.seed = 1_592
	_land.clear()
	_to.clear()
	var s := show.ev.data.sweep
	var n := d.ships * 2
	var foes := PackedVector2Array()
	for e in show.ev.host.enemies():
		if e is Node2D and is_instance_valid(e) and _view.has_point((e as Node2D).global_position):
			foes.append((e as Node2D).global_position)
	for i in n:  # 왼쪽 3분의 1을 왼 날개가, 오른쪽 3분의 1을 오른 날개가 나눠 맡는다
		var x := s.side_part * (i + 0.5) / d.ships if i < d.ships else 1.0 - s.side_part * (n - i - 0.5) / d.ships
		_land.append(SetPieceSweep.land_u(s, x))
		_to.append(_aim(foes, x, s.side_part / d.ships * 0.5))
	for i in n:
		_land.append(0.0)
		_to.append(_aim(foes, lerpf(s.side_part, 1.0 - s.side_part, (i + 0.5) / n), 0.05))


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


func paint(part: int) -> void:
	var a := show.data
	var u := show.u
	if part == AllyShow.Part.HULL:
		_view = show.view_now()
	var n := d.ships * 2
	var size := Vector2(1.0, a.body_region.size.y / a.body_region.size.x) * d.ship_width * _view.size.x
	var fade := 1.0 - CraneWingPlan.gone(d, u)
	if part != AllyShow.Part.FIRE:
		for i in n:
			var w := CraneWingPlan.ship_of(d, i)
			var alpha := CraneWingPlan.grown(d, CraneWingPlan.feather_of(d, w.x), u, _warn) * fade
			if alpha <= 0.02:
				continue
			var kick := 0.0
			for l: float in [_land[i] - d.flight, _land[i + n] - d.flight]:
				if u >= l:
					kick = maxf(kick, 1.0 - (u - l) / maxf(d.recoil.y, 0.01))
			var wave := (u + i) * TAU * a.bob.y
			var at := _ship(i, u) + Vector2(w.y * d.recoil.x * kick, sin(wave) * a.bob.x)
			var ang := w.y * deg_to_rad(a.recoil_tilt) * kick + cos(wave) * deg_to_rad(a.rock_tilt)
			show._shadow(at + Vector2(0, size.y * a.shadow_drop), size.x, alpha)
			_rowing(at, ang, size, Color(a.body_color, a.body_color.a * alpha), w.y > 0, i)
	if part == AllyShow.Part.HULL:
		return
	for j in n * 2:
		var i := j % n
		var launch := _land[j] - d.flight
		if u < launch:
			continue
		var side := float(CraneWingPlan.ship_of(d, i).y)
		var from := _ship(i, launch) + Vector2(-side * size.x * a.muzzle_offset.x, size.y * a.muzzle_offset.y)
		_shell(from, _to[j], u - launch)
		var m := AllyShowPlan.puff(u - launch, a.puff_life * a.muzzle_life, a.puff_grow, a.puff_rise)
		if m.x > 0.0:
			show._puff(from, a.puff_size * a.muzzle_scale * m.x, m.y, float(j))
		_flash(from, (_to[j] - from).normalized(), u - launch, float(j))
		var hit := AllyShowPlan.puff(u - _land[j], a.puff_life, a.puff_grow, a.puff_rise)
		if hit.x > 0.0:
			show._puff(_to[j], a.puff_size * hit.x, hit.y, float(j * 3))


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
