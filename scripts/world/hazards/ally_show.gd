class_name AllyShow
extends Node2D
## 아군 사건의 모습 (AllyShowData, 메인 12-13 안 C 1단계): BattleEvent의 예고·치는 순간을 따라 배·기병·신기전을 그린다.
## 판정·피해·박자는 건드리지 않는다 — 사건 노드의 자리(spots)·방향(angle)·예고 시계를 읽기만 한다. 흩음은 따로 둔 rng라
## 사건 rng(자리 고르기) 순서도 그대로. 한 노드·한 아틀라스라 그리기가 묶이고, 쉬는 동안엔 아무것도 안 그린다.

## 연기 방향·돌림 흩기 (황금각, 겹치지 않게 고르게 — 조정값 아님).
const GOLDEN := 2.39996

var data: AllyShowData
var ev: BattleEvent
## 치는 순간 = 0인 시간 (예고 중 음수, 친 뒤 양수). INF = 쉬는 중.
var u: float = INF
var _spots := PackedVector2Array()
var _angle: float = 0.0
var _view := Rect2()
## 줄마다 달리는 쪽 (+1 = 사건 방향, -1 = 반대).
var _dirs := PackedFloat32Array()
var _jit := PackedVector2Array()
var _stag := PackedFloat32Array()
var _seen_strikes: int = 0
## 다 그린 _draw 수 (시험: 그림 코드가 끝까지 도는지).
var draws: int = 0
## 그린 칸 수 (마지막 _draw, 시험).
var stamps: int = 0
var _after: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(d: AllyShowData, owner_event: BattleEvent) -> void:
	data = d
	ev = owner_event
	name = "AllyShow"
	_rng.seed = 7_013
	_after = AllyShowPlan.after_window(d, _half_run())
	z_as_relative = false
	z_index = Enemy.ai_data().telegraph_rim_z - 3  # 적 몸·영웅 효과 위, 적 빨강 예고 테(22)·접점 섬광(20) 아래 — 빨강 예고가 늘 읽히게


## 지금 무엇이든 그리는 중인가 (시험·그리기 비용 도구).
func active() -> bool:
	return u != INF


## 친 뒤 모습이 끝나기까지(초) (그리기 비용 도구가 잴 구간).
func after_time() -> float:
	return _after


func _physics_process(delta: float) -> void:
	if ev == null:
		return
	var was := active()
	if ev.strikes != _seen_strikes:  # 친 순간을 먼저 (예고 끝과 같은 틱이어도 u = 0)
		_seen_strikes = ev.strikes
		u = 0.0
	elif ev.clock.warning():
		u = ev.clock.warn_elapsed() - ev.data.warn_time
	elif active():
		u += delta
		if u > _after:
			u = INF
	if active() or was:
		queue_redraw()


## 예고 시작 (BattleEvent.begin_warn이 자리를 고른 바로 뒤 부른다): 자리·방향·화면을 붙잡고 흩음을 굴린다.
func begin() -> void:
	_spots = ev.spots.duplicate()
	_angle = ev.angle
	_view = ev.host.view_rect() if ev.host else Rect2(-360, -640, 720, 1280)
	_seen_strikes = ev.strikes
	u = -ev.data.warn_time  # 앞 모습(연기 등)이 남아 있어도 끊고 새 예고부터
	var n := _spots.size() * _per_spot()
	_jit.resize(n)
	_stag.resize(n)
	for i in n:
		_jit[i] = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * data.shot_scatter
		_stag[i] = _rng.randf() * data.shot_stagger
	var hero := ev.host.player.global_position if ev.host and ev.host.player else _view.get_center()
	# 기병은 줄마다 영웅 쪽 끝에서 들어와 적 무리 쪽으로 쓸고 나간다 (영웅 뒤에서 원군이 달려 나오는 모양)
	_dirs.resize(_spots.size())
	for i in _spots.size():
		_dirs[i] = -1.0 if (_spots[i] - hero).dot(Vector2.from_angle(_angle)) < 0.0 else 1.0


func _draw() -> void:
	stamps = 0
	if not active() or _spots.is_empty() or data.atlas == null:
		return
	match data.kind:
		AllyShowData.Kind.SHIPS:
			_draw_ships()
		AllyShowData.Kind.RIDERS:
			_draw_riders()
		AllyShowData.Kind.ROCKETS:
			_draw_rockets()
	draws += 1


func _per_spot() -> int:
	return maxi(data.shots_per_spot, 1)


func _half_run() -> float:
	return ev.data.length * 0.5 + _body_size().x if ev else 0.0


func _body_size() -> Vector2:
	return Vector2(data.body_width, data.body_width * data.body_region.size.y / maxf(data.body_region.size.x, 1.0))


func _draw_ships() -> void:
	var size := _body_size()
	var a := AllyShowPlan.ship_alpha(u, ev.data.warn_time, data)
	var flight := data.fly_time + data.shot_stagger
	var sides := AllyShowPlan.ship_sides(_spots, _view)
	for i in _spots.size():
		var side := sides[i]
		var anchor := AllyShowPlan.ship_anchor(_spots[i], _view, side, size, data.body_inset)
		var launches := PackedFloat32Array()
		for k in _per_spot():
			launches.append(-flight + _stag[i * _per_spot() + k])
		_exit_smoke(i, anchor, side, launches, size)
		var pose := _ship_pose(u, i, anchor, side, launches)
		var at := Vector2(pose.x, pose.y)
		if a > 0.0:
			_shadow(at + Vector2(0, size.y * data.shadow_drop), size.x, a)
			_wake(at, side, size, a * AllyShowPlan.ship_speed(_ship_pose(u - 0.04, i, anchor, side, launches), pose, data))
			_stamp(data.body_region, at, pose.z, size, Color(data.body_color, data.body_color.a * a), side > 0.0)
		for k in _per_spot():
			var j := i * _per_spot() + k
			var to := _spots[i] + _jit[j] * ev.data.radius
			var launch := launches[k]
			var muzzle := _muzzle(_ship_pose(launch, i, anchor, side, launches), side, size)  # 쏜 자리에 남는다 (배가 밀려도)
			_shot(muzzle, to, u, launch)
			var m := AllyShowPlan.puff(u - launch, data.puff_life * data.muzzle_life, data.puff_grow, data.puff_rise)
			if m.x > 0.0:
				_puff(muzzle, data.puff_size * data.muzzle_scale * m.x, m.y, float(j))
			_flash(muzzle, AllyShowPlan.arc_dir(muzzle, to, 0.0, data.arc_height), u - launch, float(j))
		_impact(_spots[i], i)


## 배 i의 때 t 모습: (x, y) = 몸 가운데, z = 돌림 (반동·빠짐 기울기 + 물결 흔들림).
func _ship_pose(t: float, i: int, anchor: Vector2, side: float, launches: PackedFloat32Array) -> Vector3:
	var off := AllyShowPlan.ship_offset(t, ev.data.warn_time, data, data.body_width, launches)
	var wave := (t + i) * TAU * data.bob.y
	var at := anchor + Vector2(side * off.x, sin(wave) * data.bob.x)
	return Vector3(at.x, at.y, side * off.y + cos(wave) * deg_to_rad(data.rock_tilt))  # 뱃머리(가운데 쪽)가 든다


func _muzzle(pose: Vector3, side: float, size: Vector2) -> Vector2:
	var o := Vector2(-side * size.x * data.muzzle_offset.x, size.y * data.muzzle_offset.y)
	return Vector2(pose.x, pose.y) + o.rotated(pose.z)


## 물결(항적): 뱃머리에서 고물 쪽으로 흰 자취 두 줄 + 뱃머리 물보라 (진하기 = 움직이는 빠르기).
func _wake(at: Vector2, side: float, size: Vector2, alpha: float) -> void:
	if data.wake_color.a <= 0.0 or alpha <= 0.01:
		return
	var bow := at + Vector2(-side * size.x * 0.45, size.y * 0.3)
	for k in 2:
		var ln := size.x * data.wake_size.x * (1.0 - 0.25 * k)
		var c := bow + Vector2(side * ln * 0.5, size.y * 0.08 * k)
		_stamp(data.trail_region, c, 0.0, Vector2(ln, data.wake_size.y * (1.0 - 0.3 * k)),
			Color(data.wake_color, data.wake_color.a * alpha * (1.0 - 0.35 * k)), side < 0.0)  # 굵은 끝이 뱃머리
	_stamp(data.shot_region, bow, 0.0, Vector2.ONE * data.wake_size.y * 2.4, Color(data.wake_color, data.wake_color.a * alpha), false)


## 포구 불 (쏜 뒤 age초): 주황 불줄기 + 가운데 먹·테 주황 번쩍임 + 옅은 심 — 붉은색(적 예고)·금색(무력화) 아님.
func _flash(at: Vector2, dir: Vector2, age: float, seed: float) -> void:
	if data.flash_color.a <= 0.0 or age < 0.0 or age > data.flash_life:
		return
	var t := age / data.flash_life
	var fade := 1.0 - t
	var jet := Vector2(data.flash_jet.x * (0.6 + 0.6 * t), data.flash_jet.y * (1.0 - 0.5 * t))
	_stamp(data.trail_region, at + dir * jet.x * 0.5, dir.angle(), jet, Color(data.flash_color, data.flash_color.a * fade), false)
	_stamp(data.puff_region, at, seed * GOLDEN, Vector2.ONE * data.flash_size * (0.7 + 0.5 * t),
		Color(data.flash_color, data.flash_color.a * fade), false)
	_stamp(data.shot_region, at, 0.0, Vector2.ONE * data.flash_size * 0.45 * (1.0 - 0.5 * t),
		Color(data.flash_core, data.flash_core.a * fade * fade), false)


## 빠져나가는 배가 뒤에 남기는 연기: 빠지는 동안 고르게 exit_smoke번, 그때 배 자리에 남아 퍼지며 바랜다.
func _exit_smoke(i: int, anchor: Vector2, side: float, launches: PackedFloat32Array, size: Vector2) -> void:
	for k in data.exit_smoke:
		var tk := data.exit_start + data.exit_time * (k + 0.5) / data.exit_smoke
		var pf := AllyShowPlan.puff(u - tk, data.smoke_life, data.puff_grow, data.puff_rise)
		if pf.x <= 0.0:
			continue
		var p := _ship_pose(tk, i, anchor, side, launches)
		_stamp(data.puff_region, Vector2(p.x, p.y - size.y * 0.1), float(i * 5 + k) * GOLDEN, Vector2.ONE * data.puff_size * pf.x,
			Color(data.smoke_color, data.smoke_color.a * pf.y), false)


## 날아가는 것 하나: launch(음수)에 떠나 0에 닿는다.
func _shot(from: Vector2, to: Vector2, now: float, launch: float) -> void:
	var p := AllyShowPlan.flight_ratio(now, -launch)
	if p < 0.0:
		return
	var dir := AllyShowPlan.arc_dir(from, to, p, data.arc_height)
	var at := AllyShowPlan.arc_point(from, to, p, data.arc_height) - (dir * data.shot_size.x * 0.5 if data.tip_lands else Vector2.ZERO)
	if data.trail_length > 0.0:
		var tail := at - dir * data.trail_length * 0.5
		_stamp(data.trail_region, tail, dir.angle(), Vector2(data.trail_length, data.trail_width), data.trail_color, false)
	_stamp(data.shot_region, at, dir.angle(), data.shot_size, data.shot_color, false)


## 떨어진 자리 i: 연기 puff_count개 (나이 = u).
func _impact(spot: Vector2, i: int) -> void:
	for k in data.puff_count:
		var pf := AllyShowPlan.puff(u - k * data.puff_stagger, data.puff_life, data.puff_grow, data.puff_rise)
		if pf.x <= 0.0:
			continue
		var off := Vector2.from_angle(float(i * 7 + k) * GOLDEN) * ev.data.radius * data.puff_spread * float(k)
		_puff(spot + off, data.puff_size * pf.x, pf.y, float(i * 3 + k))


func _draw_riders() -> void:
	for i in _spots.size():  # 줄마다 무리 하나 (지금 데이터는 줄 하나)
		_draw_rider_line(_spots[i], _dirs[i] if i < _dirs.size() else 1.0)


func _draw_rider_line(c: Vector2, dir: float) -> void:
	var size := _body_size()
	var along := Vector2.from_angle(_angle) * dir
	var across := along.orthogonal()
	var half_run := _half_run()
	# 먼지·말발굽 자취: 무리가 지나간 자리에 dust_step마다
	var steps := int(half_run * 2.0 / data.dust_step)
	for k in steps + 1:
		var s := -half_run + k * data.dust_step
		var age := AllyShowPlan.dust_age(u, s + half_run, half_run, data.sweep_time) - data.sweep_time * 0.5
		var pf := AllyShowPlan.puff(age, data.puff_life, data.puff_grow, data.puff_rise)
		if pf.x <= 0.0:
			continue
		var p := c + along * s
		_stamp(data.trail_region, p, along.angle(), Vector2(data.dust_step * data.trail_overlap, data.trail_width),
			Color(data.trail_color, data.trail_color.a * pf.y), false)
		_puff(p + across * (ev.data.half_width * data.dust_side * (1.0 if k % 2 == 0 else -1.0)), data.puff_size * pf.x, pf.y, float(k))
	if not AllyShowPlan.sweeping(u, data.sweep_time, AllyShowPlan.sweep_tail(data, half_run)):
		return
	var head := AllyShowPlan.sweep_offset(u, half_run, data.sweep_time)
	var flip := along.x < 0.0
	var rot := along.angle() + (PI if flip else 0.0)
	for k in data.body_count:
		var lane := (float(k % 3) - 1.0) * ev.data.half_width * data.lane_spread
		var back := float(k) * data.body_gap * 0.5
		var bob := absf(sin((u + k * data.bob_phase) * TAU * data.bob.y)) * data.bob.x
		var p := c + along * (head - back) + across * lane + Vector2.UP * bob
		_shadow(p + Vector2(0, size.y * data.shadow_drop), size.x, 1.0)
		_stamp(data.body_region, p, rot, size, data.body_color, flip)


func _draw_rockets() -> void:
	var flight := data.fly_time + data.shot_stagger
	var base_y := _view.end.y + data.launch_margin
	for i in _spots.size():
		for k in _per_spot():
			var j := i * _per_spot() + k
			var to := _spots[i] + _jit[j] * ev.data.radius
			var from := Vector2(lerpf(_view.get_center().x, to.x, data.launch_pull) + (float(k) - (_per_spot() - 1) * 0.5) * data.launch_gap, base_y)
			var launch := -flight + _stag[j]
			_shot(from, to, u, launch)
			if data.stuck_time > 0.0 and u >= 0.0 and u <= data.stuck_time:  # 꽂힌 화살: 그림 앞쪽만, 촉이 날던 화살과 같은 자리(to)
				var dir := AllyShowPlan.arc_dir(from, to, 1.0, data.arc_height)
				var r := data.shot_region
				var part := data.stuck_part
				var head := Rect2(r.position + Vector2(r.size.x * (1.0 - part), 0), Vector2(r.size.x * part, r.size.y))
				var w := data.shot_size.x * part
				_stamp(head, to - dir * w * 0.5, dir.angle(), Vector2(w, data.shot_size.y),
					Color(data.shot_color, data.shot_color.a * (1.0 - u / data.stuck_time)), false)
		_impact(_spots[i], i)


func _shadow(at: Vector2, width: float, alpha: float) -> void:
	if data.body_shadow.a <= 0.0:
		return
	var w := width * data.shadow_scale
	_stamp(data.puff_region, at, 0.0, Vector2(w, w * data.shadow_height), Color(data.body_shadow, data.body_shadow.a * alpha), false)


func _puff(at: Vector2, size: float, alpha: float, seed: float) -> void:
	_stamp(data.puff_region, at, seed * GOLDEN, Vector2(size, size), Color(data.puff_color, data.puff_color.a * alpha), false)


## 아틀라스 칸 하나를 at 가운데에 ang만큼 돌려 size로 그린다 (flip = 좌우 뒤집기).
func _stamp(region: Rect2, at: Vector2, ang: float, size: Vector2, col: Color, flip: bool) -> void:
	draw_set_transform(at, ang, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect_region(data.atlas, Rect2(-size * 0.5, size), region, col)
	stamps += 1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
