class_name AllyShow
extends Node2D
## 아군 사건의 모습 (AllyShowData, 메인 12-13 안 C 1단계): BattleEvent의 예고·치는 순간을 따라 배·기병·신기전을 그린다.
## 판정·피해·박자는 건드리지 않는다 — 사건 노드의 자리(spots)·방향(angle)·예고 시계를 읽기만 한다. 흩음은 따로 둔 rng라
## 사건 rng(자리 고르기) 순서도 그대로. 한 노드·한 아틀라스라 그리기가 묶이고, 쉬는 동안엔 아무것도 안 그린다.

## 연기 방향·돌림 흩기 (황금각, 겹치지 않게 고르게 — 조정값 아님).
const GOLDEN := 2.39996
## 배 그리기 몫 (AllyShipPainter.paint의 part): 둘 다 / 몸 층 / 위 층.
enum Part { ALL, HULL, FIRE }
## 배 그리기 스크립트는 이름(class_name)으로 가리키지 않고 실행 때 불러온다 — 그쪽이 AllyShow를 타입으로 쓰니
## 서로 가리키면 순환 타입 참조가 되어 내보낸 빌드에서 스크립트가 깨진다 (20.2 boss_break 사고, 12-15 Codex build205).
const SHIP_PAINTER := "res://scripts/world/hazards/ally_ship_painter.gd"
const DRAGON_PAINTER := "res://scripts/world/hazards/ally_dragon_painter.gd"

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
## 그린 칸 수 (마지막 다시 그리기, 이 노드 + 몸 층, 시험).
var stamps: int = 0
var _after: float = 0.0
var _rng := RandomNumberGenerator.new()
## 배 그리기 (ally_ship_painter.gd, 느슨한 타입), 몸 층 (body_under: 적·영웅 몸 아래 z 0 층 — 배가 몸을 가리지 않게, 12-15).
var _ships: RefCounted
var _hull: Node2D
## 지금 그리는 캔버스 (_stamp가 그릴 곳: 이 노드 또는 몸 층).
var _cv: CanvasItem = self
## 모습 시험 (12-16 안 가·나·다·라, AllyLookPaint — data.look이 켜졌을 때만, 끄면 null이라 예전 그대로).
var _lp: AllyLookPaint
## 역사 장면의 순간 겹 (data.moment가 있을 때만).
var _moment: SetPieceMoment
## 이번 그리기에서 뒤로 미룬 플립북 몸 [자리, 돌림, 크기, 뒤집기, 칸].
var _sheet_queue: Array = []


func _init(d: AllyShowData, owner_event: BattleEvent) -> void:
	data = d
	ev = owner_event
	name = "AllyShow"
	_rng.seed = 7_013
	_after = AllyShowPlan.after_window(d, _half_run())
	z_as_relative = false
	z_index = Enemy.ai_data().telegraph_rim_z - 3  # 적 몸·영웅 효과 위, 적 빨강 예고 테(22)·접점 섬광(20) 아래 — 빨강 예고가 늘 읽히게
	if d.kind == AllyShowData.Kind.SHIPS:
		_ships = load(SHIP_PAINTER).new(self)
	elif d.kind == AllyShowData.Kind.DRAGON:
		_ships = load(DRAGON_PAINTER).new(self)
	if d.body_under:  # 무대(Arena) 안 사건 자리 그대로 z 0: 바닥 위, 적·영웅 몸 아래 (나무 순서)
		_hull = Node2D.new()
		_hull.name = "Hull"
		_hull.z_as_relative = false
		_hull.z_index = 0
		_hull.draw.connect(_draw_hull)
		add_child(_hull)
	if AllyLook.on(d.look):
		_lp = AllyLookPaint.new(self)
	if d.moment:
		_moment = SetPieceMoment.new(self, d.moment)
		add_child(_moment)
		_after = maxf(_after, d.moment.after_time())


func _ready() -> void:
	if _lp:
		_lp.warm()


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
	if _lp:
		_lp.tick()
	if active() or was:
		stamps = 0  # 이 틱에 그릴 칸 (이 노드 + 몸 층)
		queue_redraw()
		if _hull:
			_hull.queue_redraw()


## 예고 시작 (BattleEvent.begin_warn이 자리를 고른 바로 뒤 부른다): 자리·방향·화면을 붙잡고 흩음을 굴린다.
func begin() -> void:
	_angle = ev.angle
	_view = ev.host.view_rect() if ev.host else Rect2(-360, -640, 720, 1280)
	_spots = AllyShowPlan.with_extras(ev.spots, data, _view, _rng)
	if _moment:
		_moment.begin(ev.spots)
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
	if not active() or _spots.is_empty() or data.atlas == null:
		return
	match data.kind:
		AllyShowData.Kind.SHIPS:
			_ships.call(&"paint", Part.FIRE if _hull else Part.ALL)
		AllyShowData.Kind.RIDERS:
			_draw_riders()
		AllyShowData.Kind.ROCKETS:
			_draw_rockets()
		AllyShowData.Kind.DRAGON:
			_ships.call(&"paint")
	if _lp:
		_lp.draw_rings()
	draws += 1


## 몸 층 그리기 (배 몸·그림자·물결·빠질 때 연기).
func _draw_hull() -> void:
	if not active() or _spots.is_empty() or data.atlas == null or _ships == null:
		return
	_cv = _hull
	_ships.call(&"paint", Part.HULL)
	_cv = self


func _per_spot() -> int:
	return maxi(data.shots_per_spot, 1)


func _half_run() -> float:
	return ev.data.length * 0.5 + _body_size().x if ev else 0.0


func _body_size() -> Vector2:
	return Vector2(data.body_width, data.body_width * data.body_region.size.y / maxf(data.body_region.size.x, 1.0))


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
	if data.shot_upright:  # 나비·포도송이: 바로 서서, 날갯짓이면 폭을 접었다 편다
		var flap := absf(cos((now - launch) * TAU * data.shot_flap)) * 0.75 + 0.25 if data.shot_flap > 0.0 else 1.0
		_stamp(data.shot_region, at, 0.0, Vector2(data.shot_size.x * flap, data.shot_size.y), data.shot_color, to.x < from.x)
		return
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
	_sheet_queue.clear()
	for i in _spots.size():  # 줄마다 무리 하나
		_draw_rider_line(_spots[i], _dirs[i] if i < _dirs.size() else 1.0)
	for q in _sheet_queue:  # 플립북 몸은 그림자·먼지(아틀라스)를 다 그린 뒤 한 번에 — 그림이 번갈아 묶음이 깨지지 않게
		_sheet_cell(q[0], q[1], q[2], q[3], q[4])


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
	if _lp:
		_lp.rider_trail(c, along, across, half_run)
	var flip := along.x < 0.0
	var rot := along.angle() + (PI if flip else 0.0)
	for k in data.body_count:
		var lane := (float(k % 3) - 1.0) * ev.data.half_width * data.lane_spread
		var back := float(k) * data.body_gap * 0.5
		var bob := absf(sin((u + k * data.bob_phase) * TAU * data.bob.y)) * data.bob.x
		var p := c + along * (head - back) + across * lane + Vector2.UP * bob
		if data.body_sheet:  # 구운 달리기 플립북: 걸음·오르내림은 그림 안에 있다
			_sheet_body(c + along * (head - back) + across * lane, rot, size, flip, k)
			continue
		if _lp:
			_lp.rider_body(c + along * (head - back) + across * lane, rot, size, flip, k)
			continue
		_shadow(p + Vector2(0, size.y * data.shadow_drop), size.x, 1.0)
		_stamp(data.body_region, p, rot, size, data.body_color, flip)


func _draw_rockets() -> void:
	var flight := data.fly_time + data.shot_stagger
	var base_y := _view.position.y - data.launch_margin if data.launch_top else _view.end.y + data.launch_margin
	for i in _spots.size():
		for k in _per_spot():
			var j := i * _per_spot() + k
			var to := _spots[i] + _jit[j] * ev.data.radius
			var from := Vector2(lerpf(_view.get_center().x, to.x, data.launch_pull) + (float(k) - (_per_spot() - 1) * 0.5) * data.launch_gap, base_y)
			var launch := -flight + _stag[j]
			if _lp:
				_lp.rocket_trail(from, to, launch, -launch)  # 촉이 launch에 떠나 0에 닿는다 (_shot과 같게)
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


func _sheet_body(p: Vector2, rot: float, size: Vector2, flip: bool, k: int) -> void:
	var f := posmod(int(floor((u + k * data.bob_phase) * data.body_fps)), maxi(data.body_frames, 1))
	var cols := maxi(data.body_cols, 1)
	var r := data.body_region
	var cell := Rect2(r.position + Vector2(f % cols, f / cols) * r.size, r.size)
	_shadow(p + Vector2(0, size.y * data.shadow_drop), size.x, 1.0)
	_sheet_queue.append([p, rot, size, flip, cell])


func _sheet_cell(p: Vector2, rot: float, size: Vector2, flip: bool, cell: Rect2) -> void:
	_cv.draw_set_transform(p, rot, Vector2(-1.0 if flip else 1.0, 1.0))
	_cv.draw_texture_rect_region(data.body_sheet, Rect2(-size * 0.5, size), cell, data.body_color)
	_cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	stamps += 1


func _shadow(at: Vector2, width: float, alpha: float) -> void:
	if data.body_shadow.a <= 0.0:
		return
	var w := width * data.shadow_scale
	_stamp(data.puff_region, at, 0.0, Vector2(w, w * data.shadow_height), Color(data.body_shadow, data.body_shadow.a * alpha), false)


func _puff(at: Vector2, size: float, alpha: float, seed: float) -> void:
	_stamp(data.puff_region, at, seed * GOLDEN, Vector2(size, size), Color(data.puff_color, data.puff_color.a * alpha), false)


## 아틀라스 칸 하나를 at 가운데에 ang만큼 돌려 size로 그린다 (flip = 좌우 뒤집기).
func _stamp(region: Rect2, at: Vector2, ang: float, size: Vector2, col: Color, flip: bool) -> void:
	if _lp:  # 시험: 사각 도형으로 (자취·휜 몸과 한 묶음)
		AllyLook.quad(_cv, data.atlas, region, at, ang, size, col, flip)
		stamps += 1
		return
	_cv.draw_set_transform(at, ang, Vector2(-1.0 if flip else 1.0, 1.0))
	_cv.draw_texture_rect_region(data.atlas, Rect2(-size * 0.5, size), region, col)
	stamps += 1
	_cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
