class_name BeatCall
extends RefCounted
## 북이 울리면 줄에서 기다리던 무리가 차례를 앞당겨 들어온다 (메인 12-26, BeatBuff × GruntSquads). 값은 TroopMoraleData "③ 북이 부르면".
## 보통은 하나, 어려움은 하나 + 몰려오는 동안 이어받는 사이가 짧아짐, 지옥은 서로 다른 쪽의 둘. 함께 들어와 있는 무리 최대(GruntSquadData.most)는 넘지 않는다.
## 부를 무리가 없으면 아무도 몸을 낮추지 않고, 들어온 졸병의 걸음만 빨라진다.


## 줄에 서서 기다리는 졸병인가 (북이 부르지 않으면 걸음도 몸짓도 받지 않는다).
static func waits(o: Enemy) -> bool:
	var s := GruntSquads.squad_of(o.brain.id) if o.brain else null
	return s != null and not s.inside


## 북잡이가 화면 안쪽에 있어 부르는 것이 보이나 (잴 수 없으면 참).
static func seen(e: Enemy, d: TroopMoraleData) -> bool:
	return FightSense.on_screen(e.get_parent(), e.global_position, d.call_edge) != 0


## 북잡이가 더 기다릴 까닭이 있나 (BeatBuff): 앞으로 left초 안에 부를 무리가 준비될 때만. 준비될 무리가 아예 없으면 거짓 — 바로 쳐서 제 주기를 지킨다.
## 둘을 부르는 난이도 (지옥)는 한 무리가 준비됐어도 다른 쪽의 짝을 기다린다 (메인 12-26).
static func waits_for(e: Enemy, now: float, left: float, d: TroopMoraleData) -> bool:
	var sd := GruntSquadData.get_default()
	var want := mini(_room(sd, now), int(sd.at(d.call_squads)))
	if want <= 0 or not seen(e, d):
		return false
	var able: Array = []
	var soon: Array = []  # 준비된 무리까지
	for s in GruntSquads._squads:
		if not s.inside and GruntSquads._mid(s).distance_to(e.global_position) <= d.call_radius:
			if _fits(s, sd, now):
				able.append(s)
			elif not _soon(s, sd, now, left):
				continue
			soon.append(s)
	if able.is_empty():
		return not soon.is_empty()
	return want > 1 and _two_sides(able, sd).is_empty() and not _two_sides(soon, sd).is_empty()


## left초 안에 하나라도 칠 수 있게 되나 (오래 쉬는 무리, 멀리 선 무리, 들어와 설 자리가 없는 무리, 그때도 움찔해 있을 무리는 아님).
static func _soon(s: GruntSquads.Squad, sd: GruntSquadData, now: float, left: float) -> bool:
	return GruntSquads._near(s) < sd.reach and not _shaken(s, now + left) \
			and s.ids.any(func(id: int) -> bool: return (GruntSquads._men[id] as GruntSquads.Man).ready_in <= sd.lead + left) and GruntTurns.has_room(s, sd)


## 북소리가 난 순간: 북소리를 들은 (heard) 기다리는 무리 가운데 부를 무리. 부른 무리는 call_lead초 동안 예고를 시작하지 않는다 (사람이 듣고 준비할 틈).
static func pick(heard: Array, now: float, d: TroopMoraleData) -> Array:
	var sd := GruntSquadData.get_default()
	var able: Array = []
	var shaken: Array = []  # 움찔한 졸병이 든 무리는 부르지 않는다
	for o: Enemy in heard:
		if o.brain and TroopFlinch.flinching(o):
			shaken.append(GruntSquads.squad_of(o.brain.id))
	for o: Enemy in heard:
		var s := GruntSquads.squad_of(o.brain.id) if o.brain else null
		if s and not able.has(s) and not shaken.has(s) and _fits(s, sd, now):
			able.append(s)
	able.sort_custom(func(a: GruntSquads.Squad, b: GruntSquads.Squad) -> bool: return a.since < b.since if a.since != b.since else GruntSquads._near(a) < GruntSquads._near(b))  # 가장 오래 기다린 무리부터
	var room := mini(_room(sd, now), int(sd.at(d.call_squads)))
	var out: Array = []
	if room > 1:
		out = _two_sides(able, sd)
	if out.is_empty() and room > 0 and not able.is_empty():
		out = [able[0]]
	for s: GruntSquads.Squad in out:
		s.tell_at = now + d.call_lead
	return out


## 몰려오는 순간: 부른 무리가 들어온다 (그사이 스스로 들어왔거나, 자리가 찼거나, 칠 수 없게 됐으면 그대로).
static func go(called: Array, now: float, d: TroopMoraleData) -> void:
	var sd := GruntSquadData.get_default()
	GruntSquads._relay_until = now + d.rush_time
	GruntSquads._relay_k = sd.at(d.relay_mult)
	for s: GruntSquads.Squad in called:
		if GruntSquads._squads.has(s) and _room(sd, now) > 0 and _fits(s, sd, now):
			GruntTurns.enter(s, true, sd, now)


static func stop() -> void:
	GruntSquads._relay_until = -INF


## 앞 무리가 들어온 뒤 다음 무리까지의 사이에 곱하는 값 (GruntTurns.run).
static func relay(now: float) -> float:
	return GruntSquads._relay_k if now < GruntSquads._relay_until else 1.0


static func _room(sd: GruntSquadData, now: float) -> int:
	return int(sd.at(sd.most)) - GruntSquads._squads.filter(func(s: GruntSquads.Squad) -> bool: return s.inside).size() - GruntTurns.coming(now)


static func _fits(s: GruntSquads.Squad, sd: GruntSquadData, now: float) -> bool:
	return not _shaken(s, now) and GruntTurns._can_go(s, sd, now, true) and GruntTurns.has_room(s, sd)


## at 때에 움찔이 안 풀렸을 졸병이 하나라도 있는 무리인가.
static func _shaken(s: GruntSquads.Squad, at: float) -> bool:
	return s.ids.any(func(id: int) -> bool:
		var a := (GruntSquads._men[id] as GruntSquads.Man).attack
		return is_instance_valid(a) and TroopFlinch.shaken(a, at))


## 서로 다른 쪽(split 넘게)에 선 두 무리: 오래 기다린 무리가 든 짝부터.
static func _two_sides(able: Array, sd: GruntSquadData) -> Array:
	for i in able.size():
		for k in range(i + 1, able.size()):
			if GruntTurns._apart(able[i], able[k]) >= sd.at(sd.split):
				return [able[i], able[k]]
	return []
