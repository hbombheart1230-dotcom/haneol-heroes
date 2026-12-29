extends SetPiecePainter
## 경복궁 주화 일제 발사 (33 → 36, RocketFanSceneData): 군사가 심지를 대면 화살통에서 주화가 솟고 주둥이에서 흰 연기가 뭉게뭉게 터진다.
## 닿은 자리는 한 번 크게 터지고 (붓 불 부채 + 널조각) 먹 연기와 튄 그을음으로 이어진다. 때와 자리는 RocketFanPlan (판정과 같음).
## 몸 아래 층: 그을음·군사·통·주둥이와 길의 연기. 위 층: 주화·불·터짐의 연기와 널조각 (필살 예고 동안은 아래). 그림마다 그리기 한 번.

const LATE_NEAR := 160.0  ## 화면 밖 이만큼(px) 안의 졸병도 미리 겨눈다: 쓸기 뒤에 들어오면 들어오는 때에 쓰러진다
const LATE_FALL := 0.1  ## 그때 화살이 닿기까지 (초)
const UNEVEN := [1.0, 0.78, 1.16, 0.88, 1.08, 0.7]
const CELL_FULL := 8
const CELL_EMPTY := 9
const CELL_ROCKET := 10
enum Pose { STEP, LIGHT, BRACE, LOOK }

var d: RocketFanSceneData
var shots: Array[RocketFanPlan.Shot] = []
var aims: Dictionary = {}  ## 졸병 instance id → 그 졸병의 주화
var _fires: Array[PackedFloat32Array] = []  # 통마다 떠나는 때 (차례 순, 졸병 몫은 빼고)
var _sheet: SetPieceCrowd
var _q := QuadBatch.new()
var _size := Vector2.ZERO
var _all: Array[RocketFanPlan.Shot] = []  # 주화 모두 (졸병 몫까지)
var _seen_u := INF
var _shook := PackedByteArray()


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as RocketFanSceneData
	_sheet = SetPieceCrowd.new(d.crowd, d.seed_value)


func begin() -> void:
	super()
	aims.clear()
	_size = view().size
	pin(-1)  # 우리 군사가 설 땅은 장면을 열 때 정한다
	shots = RocketFanPlan.shots(d, sweep(), _size)
	_all = shots.duplicate()
	_seen_u = INF
	_fires.clear()
	for c in d.cases.size():
		var line: Array = []
		for s in shots:
			if s.from == c:
				line.append(s.land - s.fly)
		line.sort()
		_fires.append(PackedFloat32Array(line))
	_shook.resize(d.cases.size() + 1)
	_shook.fill(0)


func paint(part: int) -> void:
	var u: float = show.u
	if shots.is_empty():
		begin()
	reds.look()
	_launch(u)
	if part != AllyShow.Part.FIRE:
		_soot(u)
		_crew(u)
		_smoke(u)
	if reds.tops(part):
		_burst_smoke(u)
		_flames(u)
		_rockets(u)
		_chips(u)


## 떠나는 주화의 과녁을 땅에 박는다. 졸병 몫은 닿을 때까지 그 졸병을 따라간다.
func _launch(u: float) -> void:
	if u == _seen_u:  # 두 층이 같은 프레임에 두 번 부른다
		return
	_seen_u = u
	var o := view().position
	var hero := _hero()
	for s in shots:
		if s.pin == Vector2.INF and u >= s.land - s.fly:
			s.pin = o
			s.skip = (o + s.to).distance_to(hero) < d.hero_clear
	for s: RocketFanPlan.Shot in aims.values():
		s.skip = false
	for pair in SetPieceReact.targets(show.ev):
		var en := MetaRef.valid(pair[0]) as Enemy
		var p := en.global_position - o
		if pair[1] < 1.0 or not Rect2(Vector2.ZERO, _size).grow(LATE_NEAR).has_point(p):
			continue
		var out := not Rect2(Vector2.ZERO, _size).has_point(p)
		var id := en.get_instance_id()
		var s: RocketFanPlan.Shot = aims.get(id)
		if s == null:
			if u >= 0.0:  # 큰 타 뒤에 들어온 졸병은 안 맞는다: 겨누지 않는다
				continue
			s = RocketFanPlan.Shot.new()
			s.big = true
			s.own = fposmod(aims.size() * 0.618034 + 0.3, 1.0)
			s.from = RocketFanPlan.nearest(d, p, _size)
			s.land = maxf(sweep().land_u(p, _size), u)
			aims[id] = s
			_all.append(s)
		elif u > s.land:
			continue
		s.skip = out  # 아직 화면 밖: 손에 들고 있다가, 들어와 쓰러지는 때에 바로 뒤따라 닿는다
		if out and u >= 0.0:
			s.land = -INF  # 끝내 안 들어왔다
			s.pin = Vector2.INF
			continue
		s.to = p
		s.pin = o
		s.land = maxf(sweep().land_u(p, _size), u + (LATE_FALL if out else 0.0))
		s.fly = RocketFanPlan.fly_time(d, s.from, p, _size)
	for c in _fires.size():
		if _shook[c] == 0 and not _fires[c].is_empty() and u >= _fires[c][0]:
			_shake(c, d.shake)
	if _shook[-1] == 0 and u >= d.finale_land.x:
		_shake(_fires.size(), d.shake * 2.0)


func _shake(n: int, much: float) -> void:
	_shook[n] = 1
	if Feedback.instance and much > 0.0:
		Feedback.instance.add_trauma(much, Vector2.UP)


## 길 위의 자리: 통은 처음 화면의 땅에, 과녁은 떠날 때 화면의 땅에.
func _where(s: RocketFanPlan.Shot, f: float) -> Vector2:
	return RocketFanPlan.pos(d, s, f, _size) + pin(-1).lerp(s.pin, f)


## 통 c가 마지막으로 쏜 지 몇 초 (아직이면 INF).
func _since(c: int, u: float) -> float:
	var out := INF
	for t in _fires[c]:
		if t <= u:
			out = u - t
	return out


## 군사 c의 [자세(-1 = 없음), 제자리에서 옆으로 난 거리, 물러나는 중인가].
func pose(c: int, u: float) -> Array:
	var line := _fires[c]
	var enter := line[0] - d.ready - d.step_time
	var leave := line[-1] + d.linger + 0.1 * c
	if u < enter or u >= leave + d.step_time:
		return [-1, 0.0, false]
	if u < enter + d.step_time:
		var t := (u - enter) / d.step_time
		return [Pose.STEP, -d.step_far * (1.0 - t) * (1.0 - t), false]
	if u >= leave:
		var t := (u - leave) / d.step_time
		return [Pose.STEP, -d.step_far * t * t, true]
	if _since(c, u) < d.brace:
		return [Pose.BRACE, 0.0, false]
	return [Pose.LIGHT if u < line[-1] else Pose.LOOK, 0.0, false]


func _crew(u: float) -> void:
	var o := pin(-1)
	var a := 0.45 if reds.big else 1.0
	_sheet.open()
	for c in d.cases.size():
		var p := pose(c, u)
		if p[0] < 0:
			continue
		var line := _fires[c]
		var at := o + d.cases[c] * _size
		var here := minf(clampf((u - line[0] + d.ready + d.step_time) / 0.12, 0.0, 1.0), clampf((line[-1] + d.linger + 0.1 * c + d.step_time - u) / d.step_time, 0.0, 1.0))
		var hit := maxf(1.0 - _since(c, u) / 0.16, 0.0)
		var box := Rect2(-d.crowd.foot * d.crowd.size, d.crowd.size)
		var spent: bool = u >= line[-1]
		_sheet.quad(CELL_EMPTY if spent else CELL_FULL, Transform2D(deg_to_rad(-d.case_kick.y * hit), at - Vector2(d.case_kick.x * hit, 0.0)), box, Color(1, 1, 1, a * here))
		_sheet.quad(c % 2 * 4 + p[0], Transform2D(0.0, Vector2(-1.0 if p[2] else 1.0, 1.0), 0.0, at + d.man_at + Vector2(p[1], 0.0)), box, Color(1, 1, 1, a * minf(2.0 * (1.0 - absf(p[1]) / d.step_far), 1.0)))
	show.stamps += _sheet.flush(show._cv)


## 주둥이의 큰 덩이와 지나간 자리의 덩이, 군사·통 밑 그림자 (모두 아군 그림판 한 장).
func _smoke(u: float) -> void:
	_q.open()
	var o := pin(-1)
	for c in d.cases.size():
		if pose(c, u)[0] >= 0:
			for at: Vector2 in [d.cases[c] * _size, d.cases[c] * _size + d.man_at]:
				_puff(show.data.puff_region, o + at, 0.0, d.ground_shadow, Color(0.03, 0.02, 0.02, 0.4))
	var n := 0
	for s: RocketFanPlan.Shot in _all:
		n += 1
		if s.pin == Vector2.INF or s.skip:
			continue
		var age := u - s.land + s.fly
		if age < 0.0:
			continue
		var q: float = UNEVEN[n % UNEVEN.size()] * (1.25 if s.big else 1.0)
		var m := _where(s, 0.0)
		var out := 1.0 - pow(1.0 - minf(age / 0.3, 1.0), 2.0)
		var way := Vector2.from_angle(lerpf(-2.9, -0.25, fposmod(n * 0.618034, 1.0)))
		_cloud(m + way * 74.0 * out * q + Vector2(0, 26.0 * (1.0 - out)), d.mouth_smoke.x * q, age / d.mouth_smoke.y, n)
		for k in d.trail_puffs:
			var f := (k + 0.7) / (d.trail_puffs + 0.6)
			f *= f * 0.45 + 0.55  # 통 가까이에 더 촘촘히
			var old := age - f * s.fly
			if old > 0.0:
				var drift := Vector2(sin(n * 1.7 + k * 2.1) * 26.0, -14.0) * old / d.trail_smoke.y
				_cloud(_where(s, f) + drift, d.trail_smoke.x * q * UNEVEN[(n + k * 2) % UNEVEN.size()] * lerpf(1.15, 0.7, f), old / d.trail_smoke.y, n + k)
	show.stamps += _q.flush(show._cv, show.data.atlas)


## 연기 한 덩이 (t = 걷힌 몫 0~1): 먹빛 테 속에 흰 덩이. 확 부풀고, 걷힐 때는 아래부터 풀린다.
func _cloud(at: Vector2, big: float, t: float, n: int) -> void:
	if t < 0.0 or t >= 1.0:
		return
	var s := big * (0.5 + 0.5 * (1.0 - pow(1.0 - minf(t * 3.5, 1.0), 2.0)) + 0.2 * t)
	var c := Color(d.smoke_color, d.smoke_color.a * pow(1.0 - t, 1.1) * (d.under_red if reds.big else 1.0))
	_puff(show.data.puff_region, at, n * AllyShow.GOLDEN, Vector2(s, s), c, t)
	_puff(d.smoke_core, at - Vector2(0, s * 0.03), n * 1.3, Vector2(s, s) * 0.74, c, t)


func _puff(region: Rect2, at: Vector2, ang: float, s: Vector2, c: Color, t: float = 0.0) -> void:
	var tex: Vector2 = show.data.atlas.get_size()
	_q.add(Transform2D(ang, Vector2(1.0, s.y / s.x), 0.0, at), Rect2(-Vector2(s.x, s.x) * 0.5, Vector2(s.x, s.x)), Rect2(region.position / tex, region.size / tex), c)
	for k in range(_q.pts.size() - 4, _q.pts.size()):
		var low := clampf((_q.pts[k].y - at.y) / s.y + 0.5, 0.0, 1.0)
		_q.cols[k].a *= 1.0 - low * smoothstep(0.0, 0.6, t)


## 닿은 주화마다 부른다: f(자리, 닿은 뒤 초, 크기, 번호).
func _landed(u: float, life: float, f: Callable) -> void:
	var n := 0
	for s: RocketFanPlan.Shot in _all:
		n += 1
		var age := u - s.land
		if s.pin == Vector2.INF or s.skip or age < 0.0 or age >= life:
			continue
		var at := s.pin + s.to
		var big := d.burst.y if s.big else d.burst.x
		f.call(at, age, big * (0.88 + 0.24 * s.own) * reds.squat(n, at, big * 0.7), n)


func _soot(u: float) -> void:
	_q.open()
	_landed(u, d.soot_life, func(at: Vector2, age: float, big: float, n: int) -> void:
		var a := minf(age / 0.05, 1.0) * (1.0 - smoothstep(0.5, 1.0, age / d.soot_life))
		_q.add(Transform2D(0.0, Vector2(1.0, d.soot_flat), 0.0, at) * Transform2D(n * 2.4, Vector2.ZERO), Rect2(-Vector2(big, big) * 0.44, Vector2(big, big) * 0.88), Rect2(0, 0, 1, 1), Color(d.soot_color, d.soot_color.a * a)))
	show.stamps += _q.flush(show._cv, d.soot_tex)


func _burst_smoke(u: float) -> void:
	_q.open()
	_landed(u, d.burst_smoke_life, func(at: Vector2, age: float, big: float, n: int) -> void:
		var t := maxf(age - 0.04, 0.0) / d.burst_smoke_life
		for k in 3:
			var side := (k - 1) * 0.3 + 0.12 * sin(n * 1.9 + k)
			var up := 0.18 + (0.34 + 0.12 * k) * sqrt(t)
			var s: float = big * UNEVEN[(n + k) % UNEVEN.size()] * (0.34 + 0.3 * sqrt(t))
			_puff(show.data.puff_region, at + Vector2(side * (0.7 + 0.5 * t), -up) * big, (n + k) * AllyShow.GOLDEN, Vector2(s, s), Color(d.burst_smoke, d.burst_smoke.a * (1.0 - t * t)), t))
	show.stamps += _q.flush(show._cv, show.data.atlas)


## 날아가는 주화의 불꼬리와 닿은 자리의 불 부채 (같은 붓 불꽃 한 장).
func _flames(u: float) -> void:
	_q.open()
	_landed(u, d.fire_life, func(at: Vector2, age: float, big: float, n: int) -> void:
		var t := age / d.fire_life
		for k in d.fire_fan.size():
			var q: float = UNEVEN[(n + k * 2) % UNEVEN.size()]
			var ang := deg_to_rad(d.fire_fan[k] + (q - 0.93) * 45.0)
			var far := big * 0.72 * q * (0.45 + 0.55 * sqrt(t))
			_flame(at + Vector2(0, -8), ang, Vector2(far, big * 0.34 * q * (1.0 - 0.55 * t * t)), 1.0 - t * t * t, k % 2 == 0))
	for s: RocketFanPlan.Shot in _all:
		var f := _flown(s, u)
		if f < 0.0:
			continue
		var way := _way(s, f)
		var k := (1.3 if s.big else 1.0) * (0.86 + 0.24 * sin(u * 70.0 + s.own * 30.0))
		_flame(_where(s, f) - way * d.rocket_len[1 if s.big else 0] * 0.4, way.angle() + PI, d.tail * Vector2(k * minf(0.35 + f * 5.0, 1.0), sqrt(k)), 1.0, s.own > 0.5)
	show.stamps += _q.flush(show._cv, d.flame_tex)


## 붓 불 한 가닥: 굵은 머리가 at, 흩어지는 끝이 ang 쪽.
func _flame(at: Vector2, ang: float, s: Vector2, a: float, flip: bool) -> void:
	_q.add(Transform2D(ang, at), Rect2(-s.x * 0.06, -s.y * 0.5, s.x, s.y), Rect2(0, 1, 1, -1) if flip else Rect2(0, 0, 1, 1), Color(1, 1, 1, a))


## 간 몫 (나는 중이 아니면 -1).
func _flown(s: RocketFanPlan.Shot, u: float) -> float:
	var left := s.land - u
	if s.pin == Vector2.INF or s.skip or left <= 0.0 or left > s.fly:
		return -1.0
	return pow(1.0 - left / s.fly, 1.15)


func _way(s: RocketFanPlan.Shot, f: float) -> Vector2:
	return (_where(s, minf(f + 0.03, 1.0)) - _where(s, maxf(f - 0.03, 0.0))).normalized()


func _rockets(u: float) -> void:
	_sheet.open()
	for s: RocketFanPlan.Shot in _all:
		var f := _flown(s, u)
		if f < 0.0:
			continue
		var far := d.rocket_len[1 if s.big else 0]
		var h := far * d.rocket_part.size.y * d.crowd.size.y / d.crowd.size.x
		var out := clampf(_where(s, f).distance_to(_where(s, 0.0)) / far, 0.05, 1.0)  # 통 속에 남은 꼬리는 안 그린다
		var part := Rect2(d.rocket_part.end.x - d.rocket_part.size.x * out, d.rocket_part.position.y, d.rocket_part.size.x * out, d.rocket_part.size.y)
		_sheet.quad(CELL_ROCKET + int(s.big), Transform2D(_way(s, f).angle(), _where(s, f)), Rect2(-far * out, -h * 0.5, far * out, h), Color.WHITE, part)
	show.stamps += _sheet.flush(show._cv)


func _chips(u: float) -> void:
	_q.open()
	_landed(u, d.chip_frame * 6.0, func(at: Vector2, age: float, big: float, n: int) -> void:
		var c := mini(floori(age / d.chip_frame), 5)
		var flip := n % 2 == 0
		_q.add(Transform2D(0.0, at), Rect2(Vector2(-0.5, -0.86) * big, Vector2(big, big)), Rect2((c % 3 + int(flip)) / 3.0, (c / 3) * 0.5, -1.0 / 3.0 if flip else 1.0 / 3.0, 0.5), Color.WHITE))
	show.stamps += _q.flush(show._cv, d.chip_tex)


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()
