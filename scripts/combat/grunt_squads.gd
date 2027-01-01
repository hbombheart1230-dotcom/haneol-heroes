class_name GruntSquads
extends RefCounted
## 떠돌이 근접 졸병의 작은 대형 (사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 영웅 둘레에 활꼴 줄로 서서 천천히 옆으로 옮기고,
## 차례(GruntTurns)가 된 무리만 들어와 친 뒤 물러나 다시 선다. 활꼴은 대형 자료·자리 셈 그대로 (FormationData, FormationLayout).
## 대형 머리(FormationBrain)를 그대로 쓰지 않은 까닭: 구성원이 스스로 겨누지 못해 졸병의 근접 버릇(뛰어들어 내려치기·앞질러 겨눔)이 사라지고,
## 생성기에서 한 번에 나온 같은 적만 받는다. 떠돌이는 하나씩 나와 죽을 때마다 무리가 바뀐다.


class Squad:
	var ids: Array[int] = []  # 자리 차례
	var inside := false
	var anchor := Vector2.INF  # 기다리는 줄의 가운데 (전장 좌표): 영웅이 멀거나 가까워질 때만 옮긴다 (대형 줄처럼 버티고 서게)
	var theta := 0.0  # 줄 가운데의 각 (영웅에서)
	var spin := 1.0
	var center := Vector2.INF  # 활꼴의 가운데
	var since := 0.0  # 지금 상태가 된 시각
	var struck := {}  # 들어온 뒤 친 졸병
	var tell_at := -INF  # 북이 부른 무리 (BeatCall): 이때부터 예고를 시작할 수 있다
	var coming_at := -INF  # 북이 부르는 중 (BeatBuff): 이때까지 제 차례로는 안 들어오고, 들어올 자리는 비워 둔다
	var spots := []  # 지금 자리 셈 [대형, 수, 각, 자리들]: 무리 하나가 같은 줄을 사람마다 다시 세지 않게 (40)
	var guests := {}  # 줄 끝에 자리를 부탁한 밖의 적 (ask_place) → 마지막으로 부탁한 시각


class Man:
	var squad: Squad
	var at: Vector2
	var ready_in := 0.0
	var serial := 0
	var struck_at := -INF  # 마지막 예고를 시작한 시각
	var attack: EnemyAttack
	var big := false  # 큰 몸 (무사·중장·방패병): 한 무리에 하나 (12-28)
	var seen_at := 0.0


static var _squads: Array[Squad] = []
static var _men: Dictionary = {}
static var _now := -INF
static var _out_at := -INF  # 마지막 무리가 물러난 시각
static var _owed_at := -INF  # 무리 하나가 물러났고 이어받을 무리가 아직 안 들어온 때부터 (-INF = 다 이어받았다)
static var _heard_at := -INF  # 졸병이 마지막으로 예고를 시작했거나, 곁에 졸병이 적거나, 모두 멈춰야 했던 시각 (GruntTurns.wake)
static var _calm_until := -INF  # 이때까지 조용한 것은 영웅이 번 틈이다 (움찔, TroopFlinch): 안전장치가 쉰다
static var _relay_until := -INF  # 북이 몰아치는 동안 (BeatCall) 이어받는 사이가 _relay_k배
static var _relay_k := 1.0
static var _pair_at := -1.0  # 지옥: 함께 들어올 짝을 기다리기 시작한 시각 (-1 = 안 기다림)
static var _hero := Vector2.ZERO
static var _ground := PackedVector2Array()
static var _lines: Array = []  # 생성기의 대형 줄 (FormationBrain): 그 앞에 겹쳐 서지 않는다


static func clear() -> void:
	_squads.clear()
	_men.clear()
	_now = -INF
	_out_at = -INF
	_owed_at = -INF
	_heard_at = -INF
	_calm_until = -INF
	_relay_until = -INF
	_pair_at = -1.0
	_lines = []


static func forget(id: int) -> void:
	var m: Man = _men.get(id)
	if m == null:
		return
	m.squad.ids.erase(id)
	if m.squad.ids.is_empty():
		if m.squad.inside:
			_out_at = _now
		_squads.erase(m.squad)
	_men.erase(id)


## 모두 새 공격을 멈춰야 하는 때 (전장 띠, 큰 사건, 대장 큰 한 방)나 무리 밖의 졸병이 칠 때: 안전장치의 시계를 되돌린다.
static func hush(now: float) -> void:
	_heard_at = now


static func calm(until: float) -> void:
	_calm_until = maxf(_calm_until, until)


static func quiet_for(now: float) -> float:
	return now - _heard_at


## 이 졸병은 앞으로 secs초 못 친다 (주저앉은 동안은 제 소식을 못 전한다): 앉은 무리에게 차례가 가지 않게.
static func not_ready(id: int, secs: float) -> void:
	var m: Man = _men.get(id)
	if m:
		m.ready_in = maxf(m.ready_in, secs)


static func is_inside(id: int) -> bool:
	return _men.has(id) and (_men[id] as Man).squad.inside


static func squad_of(id: int) -> Squad:
	return (_men[id] as Man).squad if _men.has(id) else null


## 졸병 하나의 지금 (매 틱): 처음이면 무리에 넣는다. 그 틱의 첫 부름이 무리들을 돌린다.
static func report(id: int, sd: GruntSquadData, now: float, hero: Vector2, ground: PackedVector2Array, at: Vector2, ready_in: float, serial: int, lines: Array = [], mode: int = 0, attack: EnemyAttack = null, big: bool = false) -> void:
	sd.mode = mode
	_hero = hero
	_ground = ground
	_lines = lines
	if now != _now:
		_tick(sd, now)
	var m: Man = _men.get(id)
	if m == null:
		m = Man.new()
		m.at = at
		m.serial = serial
		m.big = big
		_men[id] = m
		_enlist(id, m, sd, now)
	if serial > m.serial:
		m.squad.struck[id] = true
		m.struck_at = now
		_heard_at = now
	m.at = at
	m.ready_in = ready_in
	m.attack = attack
	m.serial = serial
	m.seen_at = now


## 이 졸병이 갈 자리.
static func goal(id: int, sd: GruntSquadData) -> Vector2:
	var s := squad_of(id)
	return _spot(s, s.ids.find(id), sd, s.theta)


## 줄에 자리를 부탁한다: 떠돌이 졸병이 아닌 적(호위 …)이 매 틱 부르면, 가까운 기다리는 줄 끝에 제 자리를 지켜 주고 그 자리(전장 좌표)를 돌려준다.
## 줄은 그만큼 넓어져 다른 줄과 겹치지 않는다. 기다리는 줄이 없으면 Vector2.INF (부른 쪽이 제 뜻대로). guest_hold초 안 부르면 자리를 놓는다.
## 차례와는 상관없다: 부른 적은 무리와 함께 들어가지 않고, 줄이 들어가면 다른 줄로 옮긴다.
static func ask_place(id: int, at: Vector2) -> Vector2:
	var best: Squad = null
	for s in _squads:
		if s.inside:
			s.guests.erase(id)
		elif s.guests.has(id):
			best = s
			break
		elif best == null or s.anchor.distance_squared_to(at) < best.anchor.distance_squared_to(at):
			best = s
	if best == null:
		return Vector2.INF
	best.guests[id] = _now
	return _spot(best, best.ids.size() + best.guests.keys().find(id), GruntSquadData.get_default(), best.theta)


static func _spot(s: Squad, i: int, sd: GruntSquadData, theta: float) -> Vector2:
	var d: FormationData = sd.inside if s.inside else sd.wait
	var out := Vector2.from_angle(theta)
	var n := _size(s)
	if s.spots.is_empty() or s.spots[0] != d or s.spots[1] != n or s.spots[2] != theta:
		s.spots = [d, n, theta, FormationLayout.offsets(d, n, -out)]
	return WalkArea.clamp_point(_ground, s.center + out * d.radius + (s.spots[3] as PackedVector2Array)[i])


## 자리로 가는 걸음 (길이 ≤ 1): 영웅 건너편이면 가로지르지 않고 둘레로 돌고, 닿으면 자리가 옮는 만큼만, 뒷걸음은 천천히.
static func walk(id: int, sd: GruntSquadData, me: Vector2) -> Vector2:
	var s := squad_of(id)
	var to := goal(id, sd)
	var way := (to - me) / maxf(me.distance_to(to), sd.arrive)
	var out := me - _hero
	var r := out.length()
	if r <= 1.0:
		return way
	var rad := out / r
	var turn := angle_difference(rad.angle(), (to - _hero).angle())
	if absf(turn) > sd.around and r < sd.wait.radius:
		var ring := sd.inside.radius if s.inside else sd.near
		way = (rad.orthogonal() * -signf(turn) + rad * clampf((ring - r) / sd.band, -1.0, 1.0)).limit_length(1.0)
	return way - rad * maxf(way.dot(rad) - sd.back_k, 0.0)


## 빈자리가 있는 기다리는 무리 가운데 가까운 곳에, 없으면 새 무리.
static func _enlist(id: int, m: Man, sd: GruntSquadData, now: float) -> void:
	var best: Squad = null
	for s in _squads:
		if not s.inside and s.ids.size() < sd.wait.count and _takes(s, m) and (best == null or _mid(s).distance_squared_to(m.at) < _mid(best).distance_squared_to(m.at)):
			best = s
	if best == null:
		best = Squad.new()
		best.since = now
		best.spin = 1.0 if _squads.size() % 2 == 0 else -1.0
		best.anchor = m.at
		_face(best, sd)
		_squads.append(best)
	m.squad = best
	best.ids.append(id)
	_line_up(best)


## 큰 몸은 큰 몸이 없는 무리에만: 무사 둘이 어깨를 맞대고 함께 들어오지 않게.
static func _takes(s: Squad, m: Man) -> bool:
	return not m.big or not s.ids.any(func(id: int) -> bool: return (_men[id] as Man).big)


static func _mid(s: Squad) -> Vector2:
	var sum := Vector2.ZERO
	for id in s.ids:
		sum += (_men[id] as Man).at
	return sum / maxf(s.ids.size(), 1.0)


## 자리 차례를 지금 선 각 차례로 (서로 엇갈려 지나가지 않게).
static func _line_up(s: Squad) -> void:
	var from := s.theta
	var c := s.center
	s.ids.sort_custom(func(a: int, b: int) -> bool:
		return angle_difference(from, ((_men[a] as Man).at - c).angle()) < angle_difference(from, ((_men[b] as Man).at - c).angle()))


static func _tick(sd: GruntSquadData, now: float) -> void:
	var dt := clampf(now - _now, 0.0, 0.25)
	_now = now
	for id: int in _men.keys():  # 대형에 든 적·사라진 적: 소식이 끊기면 뺀다
		if now - (_men[id] as Man).seen_at > sd.silent:
			forget(id)
	for i in _squads.size():
		var s := _squads[i]
		if s.inside:  # 영웅이 움직이면 온 쪽을 따라 고친다 (영웅 둘레를 빙 돌지 않게)
			s.center = s.center.lerp(_hero, 1.0 - exp(-dt / maxf(sd.lag, 0.01)))
			s.theta = lerp_angle(s.theta, (_mid(s) - s.center).angle(), 1.0 - exp(-3.0 * dt))
		else:
			for g: int in s.guests.keys():
				if now - s.guests[g] > sd.guest_hold:
					s.guests.erase(g)
			_hold_line(s, sd, dt)
	_merge(sd)
	if not GruntTurns.wake(sd, now):
		GruntTurns.run(sd, now)


## 혼자 남은 졸병은 자리가 있는 다른 기다리는 무리로.
static func _merge(sd: GruntSquadData) -> void:
	for s in _squads:
		if s.inside or s.ids.size() > 1:
			continue
		for o in _squads:
			if o != s and not o.inside and o.ids.size() < sd.wait.count and _takes(o, _men[s.ids[0]]):
				var id := s.ids[0]
				_squads.erase(s)
				(_men[id] as Man).squad = o
				o.ids.append(id)
				_line_up(o)
				return


static func _near(s: Squad) -> float:
	var low := INF
	for id in s.ids:
		low = minf(low, (_men[id] as Man).at.distance_to(_hero))
	return low


## 줄이 영웅을 보게: 활꼴의 가운데를 줄 뒤가 아니라 영웅 쪽에.
static func _face(s: Squad, sd: GruntSquadData) -> void:
	s.theta = (s.anchor - _hero).angle()
	s.center = s.anchor - Vector2.from_angle(s.theta) * sd.wait.radius


## 기다리는 줄: 영웅이 far보다 멀면 다가오고 near보다 가까우면 물러난다. 그 사이면 버티고 서서 천천히 옆으로.
## 다른 줄과 겹치면 비켜서고, 벽이나 구석에 막히면 걸을 수 있는 쪽으로 (옆걸음도 반대로).
static func _hold_line(s: Squad, sd: GruntSquadData, dt: float) -> void:
	var to := _hero - s.anchor
	var d := to.length()
	if d > 1.0:
		to /= d
	var v := to.orthogonal() * s.spin * sd.drift
	if d > sd.far:
		v += to * sd.advance * clampf(d / sd.far, 1.0, 2.0)
	elif d < sd.near:
		v -= to * sd.retreat
	for o in _squads:
		if o != s and not o.inside:
			v += _aside(s, o.anchor, _width(s, sd) + _width(o, sd), sd)
			var apart := angle_difference(o.theta, s.theta)
			if sd.at(sd.split) > 0.0 and absf(apart) < sd.at(sd.split) + sd.split_slack:  # 지옥: 함께 들어올 무리끼리 다른 쪽에 서게
				v += to.orthogonal() * (sd.spread if apart >= 0.0 else -sd.spread)
	for f: FormationBrain in _lines:
		if not f.is_over() and f.data.shape != FormationData.Shape.RING:
			v += _aside(s, f.anchor, _width(s, sd) + sd.line_half, sd)
	var want := s.anchor + v * dt
	s.anchor = WalkArea.clamp_point(_ground, want)
	if s.anchor != want:
		s.spin = -s.spin
	_face(s, sd)


static func _aside(s: Squad, other: Vector2, room: float, sd: GruntSquadData) -> Vector2:
	var off := s.anchor - other
	var d := off.length()
	if d >= room:
		return Vector2.ZERO
	return (off / d if d > 1.0 else Vector2.RIGHT) * sd.aside * (1.0 - d / room)


## 줄 반의 너비 (몸 하나 여유).
static func _width(s: Squad, sd: GruntSquadData) -> float:
	return 0.5 * _size(s) * sd.wait.spacing


static func _size(s: Squad) -> int:
	return s.ids.size() + (0 if s.inside else s.guests.size())
