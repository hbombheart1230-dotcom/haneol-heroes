class_name GruntSquads
extends RefCounted
## 떠돌이 근접 졸병의 작은 대형 (사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 영웅 둘레에 활꼴로 서서 옆으로 돌고,
## 한 번에 한 무리만 들어와 친 뒤 물러나 다시 선다. 활꼴은 대형 자료·자리 셈 그대로 (FormationData, FormationLayout).
## 대형 머리(FormationBrain)를 그대로 쓰지 않은 까닭: 구성원이 스스로 겨누지 못해 졸병의 근접 버릇(뛰어들어 내려치기·앞질러 겨눔)이 사라지고,
## 생성기에서 한 번에 나온 같은 적만 받는다. 떠돌이는 하나씩 나와 죽을 때마다 무리가 바뀐다.


class Squad:
	var ids: Array[int] = []  # 자리 차례
	var inside := false
	var theta := 0.0  # 활꼴 가운데의 각 (영웅에서)
	var row := 0
	var spin := 1.0
	var center := Vector2.INF  # 이 무리가 보는 영웅 자리 (조금 늦다)
	var since := 0.0  # 지금 상태가 된 시각
	var look_at := -INF
	var struck := {}  # 들어온 뒤 친 졸병


class Man:
	var squad: Squad
	var at: Vector2
	var ready_in := 0.0
	var serial := 0
	var hit_age := INF
	var seen_at := 0.0


static var _squads: Array[Squad] = []
static var _men: Dictionary = {}
static var _now := -INF
static var _out_at := -INF  # 마지막 무리가 물러난 시각
static var _hero := Vector2.ZERO
static var _ground := PackedVector2Array()


static func clear() -> void:
	_squads.clear()
	_men.clear()
	_now = -INF
	_out_at = -INF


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


static func is_inside(id: int) -> bool:
	return _men.has(id) and (_men[id] as Man).squad.inside


static func squad_of(id: int) -> Squad:
	return (_men[id] as Man).squad if _men.has(id) else null


## 졸병 하나의 지금 (매 틱): 처음이면 무리에 넣는다. 그 틱의 첫 부름이 무리들을 돌린다.
static func report(id: int, ai: EnemyAIData, now: float, hero: Vector2, ground: PackedVector2Array, at: Vector2, ready_in: float, serial: int, hit_age: float) -> void:
	_hero = hero
	_ground = ground
	if now != _now:
		_tick(ai, now)
	var m: Man = _men.get(id)
	if m == null:
		m = Man.new()
		m.at = at
		m.serial = serial
		_men[id] = m
		_enlist(id, m, ai, now)
	if serial > m.serial:
		m.squad.struck[id] = true
	m.at = at
	m.ready_in = ready_in
	m.serial = serial
	m.hit_age = hit_age
	m.seen_at = now


## 이 졸병이 갈 자리.
static func goal(id: int, ai: EnemyAIData) -> Vector2:
	var s := squad_of(id)
	return _spot(s, s.ids.find(id), ai, s.theta)


static func radius(s: Squad, ai: EnemyAIData) -> float:
	return ai.squad_in.radius if s.inside else ai.squad_wait.radius + ai.squad_row_gap * s.row


static func _spot(s: Squad, i: int, ai: EnemyAIData, theta: float) -> Vector2:
	var d: FormationData = ai.squad_in if s.inside else ai.squad_wait
	var out := Vector2.from_angle(theta)
	var p := out * d.radius + FormationLayout.offsets(d, s.ids.size(), -out)[i]  # 활꼴의 가운데 = 영웅
	return s.center + p * radius(s, ai) / d.radius


## 자리로 가는 걸음 (길이 ≤ 1): 영웅 건너편이면 가로지르지 않고 둘레로 돌고, 닿으면 자리가 옮는 만큼만, 뒷걸음은 천천히.
static func walk(id: int, ai: EnemyAIData, me: Vector2) -> Vector2:
	var s := squad_of(id)
	var to := goal(id, ai)
	var way := (to - me) / maxf(me.distance_to(to), ai.squad_arrive)
	var out := me - s.center
	var r := out.length()
	if r <= 1.0:
		return way
	var rad := out / r
	var turn := angle_difference(rad.angle(), (to - s.center).angle())
	var ring := radius(s, ai)
	if absf(turn) > ai.squad_round and r < ring + ai.squad_row_gap:
		way = (rad.orthogonal() * -signf(turn) + rad * clampf((maxf(ring, ai.squad_wait.radius * 0.7) - r) / ai.hold_band, -1.0, 1.0)).limit_length(1.0)
	return way - rad * maxf(way.dot(rad) - ai.rest_back_k, 0.0)


## 빈자리가 있는 기다리는 무리 가운데 가까운 곳에, 없으면 새 무리.
static func _enlist(id: int, m: Man, ai: EnemyAIData, now: float) -> void:
	var best: Squad = null
	for s in _squads:
		if not s.inside and s.ids.size() < ai.squad_wait.count and (best == null or _mid(s).distance_squared_to(m.at) < _mid(best).distance_squared_to(m.at)):
			best = s
	if best == null:
		best = Squad.new()
		best.center = _hero
		best.since = now
		best.spin = 1.0 if _squads.size() % 2 == 0 else -1.0
		best.theta = (m.at - _hero).angle()
		_squads.append(best)
	m.squad = best
	best.ids.append(id)
	best.look_at = -INF
	_line_up(best)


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


static func _tick(ai: EnemyAIData, now: float) -> void:
	var dt := clampf(now - _now, 0.0, 0.25)
	_now = now
	for id: int in _men.keys():  # 대형에 든 적·사라진 적: 소식이 끊기면 뺀다
		if now - (_men[id] as Man).seen_at > 3.0:
			forget(id)
	for i in _squads.size():
		var s := _squads[i]
		if s.center.distance_to(_hero) > 600.0:  # 구역을 건너뛰었다
			s.center = _hero
		s.center = s.center.lerp(_hero, 1.0 - exp(-dt / maxf(ai.squad_lag * (0.7 + 0.3 * (i % 3)), 0.01)))
		if s.inside:  # 영웅이 움직이면 온 쪽을 따라 고친다 (영웅 둘레를 빙 돌지 않게)
			s.theta = lerp_angle(s.theta, (_mid(s) - s.center).angle(), 1.0 - exp(-3.0 * dt))
			continue
		s.theta += s.spin * dt * ai.squad_drift / radius(s, ai)
		if now >= s.look_at:
			s.look_at = now + ai.squad_look
			_find_place(s, ai)
	_merge(ai)
	_turns(ai, now)


## 혼자 남은 졸병은 자리가 있는 다른 기다리는 무리로.
static func _merge(ai: EnemyAIData) -> void:
	for s in _squads:
		if s.inside or s.ids.size() > 1:
			continue
		for o in _squads:
			if o != s and not o.inside and o.ids.size() < ai.squad_wait.count:
				var id := s.ids[0]
				_squads.erase(s)
				(_men[id] as Man).squad = o
				o.ids.append(id)
				o.look_at = -INF
				_line_up(o)
				return


## 차례: 친 무리는 물러나고, 다음은 활꼴로 다 선 무리 가운데 칠 준비가 된 가까운 무리. 영웅이 기다리는 무리로 파고들면 그 무리가 맞선다.
static func _turns(ai: EnemyAIData, now: float) -> void:
	var front: Squad = null
	for s in _squads:
		if s.inside:
			front = s
	if front and now - front.since >= ai.squad_in_min and (now - front.since > ai.squad_in_max or front.ids.all(func(id: int) -> bool: return front.struck.has(id))):
		_set_inside(front, false, now)
		_out_at = now
		front = null
	var pressed: Squad = null
	for s in _squads:
		if not s.inside and _near(s) < ai.squad_pressed and (pressed == null or _near(s) < _near(pressed)):
			pressed = s
	if pressed and (front == null or (now - front.since >= ai.squad_in_min and _near(front) > _near(pressed) + 60.0)):
		if front:
			_set_inside(front, false, now)
		_set_inside(pressed, true, now)
		return
	if front or now - _out_at < ai.squad_gap:
		return
	var best: Squad = null
	for s in _squads:
		if _can_go(s, ai, now) and (best == null or _near(s) < _near(best)):
			best = s
	if best:
		_set_inside(best, true, now)


static func _near(s: Squad) -> float:
	var low := INF
	for id in s.ids:
		low = minf(low, (_men[id] as Man).at.distance_to(_hero))
	return low


static func _can_go(s: Squad, ai: EnemyAIData, now: float) -> bool:
	if s.inside:
		return false
	var ok := 0
	var off := 0.0
	for i in s.ids.size():
		var m: Man = _men[s.ids[i]]
		ok += int(m.ready_in <= ai.token_lead)
		off += m.at.distance_to(_spot(s, i, ai, s.theta))
	return ok * 2 >= s.ids.size() and (off / s.ids.size() < ai.squad_formed or now - s.since > ai.squad_wait_max) \
			and _near(s) < ai.release_radius


static func _set_inside(s: Squad, on: bool, now: float) -> void:
	s.theta = (_mid(s) - s.center).angle()
	s.inside = on
	s.since = now
	s.look_at = -INF
	s.struck.clear()
	_line_up(s)


## 설 곳: 지금 선 쪽에서 가장 가까운 열린 각 (걸을 수 있는 곳, 다른 무리와 겹치지 않게). 다 막혔으면 뒷줄.
static func _find_place(s: Squad, ai: EnemyAIData) -> void:
	var ahead := s.theta + s.spin * ai.squad_look * ai.squad_drift / radius(s, ai)
	if s.row == 0 and _open(s, ai, s.theta) and not _open(s, ai, ahead):
		s.spin = -s.spin
		return
	if s.row == 0 and _open(s, ai, s.theta):
		return
	var from := (_mid(s) - s.center).angle()
	for row in ai.squad_rows:
		s.row = row
		for k in 13:
			for side: float in [1.0, -1.0]:
				var a := from + side * k * PI / 12.0
				if _open(s, ai, a):
					s.theta = a
					_line_up(s)
					return
	s.row = 0
	s.theta = from


static func _open(s: Squad, ai: EnemyAIData, theta: float) -> bool:
	for o in _squads:
		if o != s and (o.inside or o.row == s.row) and absf(angle_difference(theta, o.theta)) < (_half(s, ai) + _half(o, ai) + ai.squad_apart):
			return false
	for i: int in [0, s.ids.size() / 2, s.ids.size() - 1]:
		if not WalkArea.contains(_ground, _spot(s, i, ai, theta)):
			return false
	return true


## 활꼴 반의 각 (기다리는 자리 기준).
static func _half(s: Squad, ai: EnemyAIData) -> float:
	return 0.5 * (s.ids.size() - 1) * ai.squad_wait.spacing / ai.squad_wait.radius
