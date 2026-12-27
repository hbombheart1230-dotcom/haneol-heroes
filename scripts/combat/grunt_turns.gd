class_name GruntTurns
extends RefCounted
## 떠돌이 졸병 무리(GruntSquads)의 차례: 앞 무리의 마지막 하나가 칠 즈음 다음 무리가 들어오기 시작한다 (쉬는 틈 없이 이어지게).
## 어려움은 더 일찍 이어지고, 지옥은 서로 다른 쪽의 두 무리가 함께 들어온다. 난이도별 값은 GruntSquadData.
## 새 무리는 설 자리가 있을 때만 들어온다 (구석): 이미 들어온 무리는 그대로 두고 줄에서 기다린다.


static func run(sd: GruntSquadData, now: float) -> void:
	var all := GruntSquads._squads
	var owed := now - GruntSquads._owed_at < sd.in_max  # 막 물러난 무리의 이어받을 무리가 아직 안 들어왔다: 그동안은 남은 무리가 붙어 있는다
	var next := not owed and all.any(func(s: GruntSquads.Squad) -> bool: return _can_go(s, sd, now, false))
	for s in all:  # 다 친 무리는 물러난다. 줄에서 이어받을 무리가 없으면 남아서 싸운다 (둘뿐이면 둘 다 붙는다)
		var age := now - s.since
		if s.inside and age >= sd.in_min and (left(s, sd) == 0 or age > sd.in_max) and next:
			enter(s, false, sd, now)
			GruntSquads._out_at = now
			if all.filter(func(o: GruntSquads.Squad) -> bool: return o.inside).size() < sd.at(sd.most):  # 앞당겨 들어와(wake) 넘친 몫이면 이어받을 것이 없다
				GruntSquads._owed_at = now
			break  # 한 틱에 한 무리만: 하나가 이어받는데 둘이 함께 빠지지 않게
	var fronts := all.filter(func(s: GruntSquads.Squad) -> bool: return s.inside)
	if _pressed(fronts, sd, now) or fronts.size() + coming(now) >= sd.at(sd.most) or (fronts.is_empty() and now - GruntSquads._out_at < sd.gap):
		return
	for f: GruntSquads.Squad in fronts:
		if left(f, sd) > sd.at(sd.next_left) and now - f.since < sd.at(sd.next_after) * BeatCall.relay(now):
			return
	var ready: Array = all.filter(func(s: GruntSquads.Squad) -> bool: return _can_go(s, sd, now, fronts.is_empty()) and (fronts.is_empty() or has_room(s, sd)))
	if ready.is_empty():
		GruntSquads._pair_at = -1.0
		return
	ready.sort_custom(func(a: GruntSquads.Squad, b: GruntSquads.Squad) -> bool: return a.since < b.since if a.since != b.since else GruntSquads._near(a) < GruntSquads._near(b))  # 가장 오래 기다린 무리부터
	var first: GruntSquads.Squad = ready[0]
	var split := sd.at(sd.split)
	if split > 0.0:  # 두 무리가 서로 다른 쪽에서: 들어와 있는 무리의 맞은쪽이거나, 짝과 함께. 짝이 될 무리가 줄에 있으면 조금 기다린다
		for s: GruntSquads.Squad in ready:
			if fronts.any(func(f: GruntSquads.Squad) -> bool: return _apart(f, s) >= split):
				_let_in([s], sd, now)
				return
		for s: GruntSquads.Squad in ready:
			if fronts.size() + coming(now) + 2 <= sd.at(sd.most) and _apart(first, s) >= split:
				_let_in([first, s], sd, now)
				return
		if GruntSquads._pair_at < 0.0:
			GruntSquads._pair_at = now
		if all.size() - fronts.size() > 1 and now - GruntSquads._pair_at < sd.pair_wait:
			return
	_let_in([first], sd, now)


## 안전장치: 곁에 졸병이 여럿인데 quiet초 동안 아무도 안 치면 칠 수 있는 무리 가운데 가장 오래 기다린 무리를 (막 물러난 무리가 곧장 되돌아오지 않게) 줄을 다 서지 않았어도 들인다. 들였으면 참. 구석이라 설 자리가 없으면 quiet_swap초까지 기다렸다가 앞 무리와 바꾼다.
static func wake(sd: GruntSquadData, now: float) -> bool:
	var close := 0
	for id: int in GruntSquads._men:
		close += int((GruntSquads._men[id] as GruntSquads.Man).at.distance_to(GruntSquads._hero) <= sd.far)
	if sd.quiet <= 0.0 or close < sd.quiet_men or now < GruntSquads._calm_until:
		GruntSquads._heard_at = now
		return false
	if now - GruntSquads._heard_at < sd.quiet or coming(now) > 0:  # 곧 북이 부른 무리가 들어온다
		return false
	var best: GruntSquads.Squad = null
	var front: GruntSquads.Squad = null  # 가장 먼저 들어온 무리
	var fronts := 0
	var roomy := false
	for s in GruntSquads._squads:
		if s.inside:
			fronts += 1
			front = s if front == null or s.since < front.since else front
		elif _can_go(s, sd, now, true):
			var fits := has_room(s, sd)
			if best == null or (fits and not roomy) or (fits == roomy and s.since < best.since):
				best = s
				roomy = fits
	if best == null:
		return false
	if front and (not roomy or fronts > sd.at(sd.most)):  # 자리가 없으면 겹쳐 들이지 않고, 더 기다렸다가 바꾼다
		if now - GruntSquads._heard_at < sd.quiet_swap or now - front.since < sd.in_min:
			return false
		enter(front, false, sd, now)
	enter(best, true, sd, now)
	GruntSquads._heard_at = now - sd.quiet + sd.quiet_step
	return true


## 들어온 무리의 졸병이 지금 치면 안 되나: 다른 졸병이 예고를 시작한 지 beat(초)가 안 지났으면 참 (넷이 한순간에 말고 차례로 치게).
## 묻기만 하고 아무것도 적지 않는다 (CommanderBeat도 미리 물어본다). 진짜 시작한 예고 수만 본다: 이번 틱에 막 시작한 것까지.
static func holds(id: int, sd: GruntSquadData, now: float) -> bool:
	var mine := GruntSquads.squad_of(id)  # 휩쓸거나 먼 데서 내닫는 동안은 무리 밖 (null)
	if mine and now < mine.tell_at:  # 북소리를 듣고 준비할 틈 (BeatCall)
		return true
	for o: int in GruntSquads._men:
		var m: GruntSquads.Man = GruntSquads._men[o]
		if o != id and ((m.attack and m.attack.windup_serial > m.serial) or now - m.struck_at < sd.at(sd.beat)):
			return true
	return false


static func _apart(a: GruntSquads.Squad, b: GruntSquads.Squad) -> float:
	return absf(angle_difference(a.theta, b.theta))


## 북이 부르는 중이라 곧 들어올 무리 수 (자리를 비워 둔다).
static func coming(now: float) -> int:
	return GruntSquads._squads.filter(func(s: GruntSquads.Squad) -> bool: return not s.inside and now < s.coming_at).size()


static func _let_in(list: Array, sd: GruntSquadData, now: float) -> void:
	for s: GruntSquads.Squad in list:
		enter(s, true, sd, now)


## 들어온 뒤 이제 칠 졸병 수: 아직 안 쳤고 곧 칠 수 있는 (쉬는 중이거나 맞고 있는 졸병을 기다리느라 차례가 멈추지 않게).
static func left(s: GruntSquads.Squad, sd: GruntSquadData) -> int:
	return s.ids.filter(func(id: int) -> bool: return not s.struck.has(id) and (GruntSquads._men[id] as GruntSquads.Man).ready_in <= sd.lead).size()


## 영웅이 기다리는 무리로 파고들면 그 무리가 맞선다 (막 물러나는 무리는 아직 가까우니 settle초 뒤부터): 자리가 있으면 더 들어오고, 없으면 멀어진 앞 무리와 바꾼다. 둘 다 아니면 줄에서 물러나며 기다린다.
static func _pressed(fronts: Array, sd: GruntSquadData, now: float) -> bool:
	var p: GruntSquads.Squad = null
	for s in GruntSquads._squads:
		if not s.inside and now - s.since > sd.settle and GruntSquads._near(s) < sd.pressed and (p == null or GruntSquads._near(s) < GruntSquads._near(p)):
			p = s
	if p == null:
		return false
	for f: GruntSquads.Squad in fronts:
		if now - f.since >= sd.in_min and GruntSquads._near(f) > GruntSquads._near(p) + sd.swap:
			enter(f, false, sd, now)
			enter(p, true, sd, now)
			return true
	if fronts.is_empty() or (fronts.size() < sd.at(sd.most) and has_room(p, sd)):
		enter(p, true, sd, now)
		return true
	return false


## 줄에서 들어갈 준비가 됐나. empty = 지금 아무도 안 들어와 있다: 줄을 다 서지 않았어도, 하나만 칠 수 있어도 들어간다 (빈 틈이 없게).
static func _can_go(s: GruntSquads.Squad, sd: GruntSquadData, now: float, empty: bool) -> bool:
	if s.inside or now < s.coming_at:  # 북이 부르는 중인 무리는 둘째 번 북에 들어온다 (BeatBuff)
		return false
	var ok := 0
	var off := 0.0
	for i in s.ids.size():
		var m: GruntSquads.Man = GruntSquads._men[s.ids[i]]
		ok += int(m.ready_in <= sd.lead)
		off += m.at.distance_to(GruntSquads._spot(s, i, sd, s.theta))
	if GruntSquads._near(s) >= sd.reach:
		return false
	return ok > 0 if empty else ok >= s.ids.size() * sd.ready_part and (off / s.ids.size() < sd.formed or now - s.since > sd.wait_max)


## 들어가 설 자리의 room 몫 이상이 걸을 수 있는 땅이고, 아직 안 친 앞 무리 졸병과 몸 하나 넘게 떨어졌나.
static func has_room(s: GruntSquads.Squad, sd: GruntSquadData) -> bool:
	var ok := 0
	for p in _in_spots(s, sd, (s.anchor - GruntSquads._hero).angle()):
		ok += int(WalkArea.clamp_point(GruntSquads._ground, p).distance_to(p) < sd.body_gap * 0.5 and _clear(p, sd))
	return ok >= ceili(s.ids.size() * sd.room)


static func _clear(p: Vector2, sd: GruntSquadData) -> bool:
	for f in GruntSquads._squads:
		if f.inside:
			for id in f.ids:
				if not f.struck.has(id) and (GruntSquads._men[id] as GruntSquads.Man).at.distance_to(p) < sd.body_gap:
					return false
	return true


static func _in_spots(s: GruntSquads.Squad, sd: GruntSquadData, theta: float) -> Array[Vector2]:
	var out := Vector2.from_angle(theta)
	var spots: Array[Vector2] = []
	for o in FormationLayout.offsets(sd.inside, s.ids.size(), -out):
		spots.append(GruntSquads._hero + out * sd.inside.radius + o)
	return spots


static func enter(s: GruntSquads.Squad, on: bool, sd: GruntSquadData, now: float) -> void:
	s.inside = on
	s.anchor = GruntSquads._mid(s)
	if not on:  # 물러날 자리는 곧장 줄의 거리에
		s.anchor = WalkArea.clamp_point(GruntSquads._ground, GruntSquads._hero + (s.anchor - GruntSquads._hero).normalized() * sd.near)
	GruntSquads._face(s, sd)
	if on:
		s.center = GruntSquads._hero
		GruntSquads._pair_at = -1.0
		GruntSquads._owed_at = -INF
	s.since = now
	s.struck.clear()
	GruntSquads._line_up(s)
