class_name CrowdBow
extends RefCounted
## 활과 졸병의 박자 재기 (32 활 차례, 메인 12-26). CrowdTally가 매 틱 부른다 (멈춘 동안은 안 부름), 게임은 읽기만. 시각은 이 자의 초.
##   [crowd-tell] 모든 적의 예고 하나씩, | 로 이음 = 이름:급:종류:묶음:물결:시작:끝:끝난 까닭:거리:화면. 급 tr 졸병 · el 정예 · mi 중장 · bo 대장.
##     묶음 = 큰 대형이면 f번호.쏘는 차례, 떠돌이 졸병 무리면 s번호, 아니면 -. 까닭 s 쳤거나 쏨 · x 끊김 · d 죽음. 거리·화면 (1 안, 0 밖)은 시작할 때.
##   [crowd-arrow] 날아간 탄 하나씩 = 급:묶음:쏜 때:영웅에 가장 가까웠던 때:그때 거리.
##   [crowd-turn] 떠돌이 졸병 무리가 들어온 때 (i)와 물러난 때 (o), 들어온 채 다 죽은 때 (x) = 시각i번호:그 뒤 들어와 있는 무리 수.
##   [crowd-bowmen] 졸병 급 활: men 나온 수 · died 죽은 수 · died_ready 그 가운데 쏠 준비가 됐는데 겨누지 않던 (기다리던) 수 · died_never 한 번도 못 겨눈 수 · sec 살아 있던 초의 합 · ready_sec 준비된 채 겨누지 않은 초의 합.

var _room := CrowdRoom.new()
var _p: Player
var _t := 0
var _open := {}  # 적 → 떠 있는 예고 [이름, 급, 종류, 묶음, 물결, 시작, 거리, 화면, 예고 번호]
var _tells: Array[String] = []
var _shots := {}  # 탄 번호 → [급, 묶음, 쏜 때, 가장 가까운 때, 그 거리]
var _arrows: Array[String] = []
var _turns: Array[String] = []
var _inside := {}
var _names := {}  # 대형·무리 → 번호
var _bow := {}  # 활 → [마지막으로 본 틱, 준비된 채 기다리나, 겨눈 적 있나]
var _men := {"men": 0, "died": 0, "died_ready": 0, "died_never": 0, "sec": 0.0, "ready_sec": 0.0}


func now() -> float:
	return _t / 60.0


## 새로 생긴 노드 (CrowdTally._on_added): 적의 탄이면 따라간다.
func added(x: Node) -> void:
	var a := x as EnemyArrow
	if a == null:
		return
	var e := MetaRef.valid(a.shooter) as Enemy
	_shots[a.get_instance_id()] = [CrowdTally.tier(e) if e and e.data else "-", _group(e) if e else "-", now(), now(), INF]


func tick(p: Player, list: Array[Node], half: Vector2) -> void:
	_p = p
	_t += 1
	var here := p.global_position
	var seen := {}
	var live := []
	var bodies: Array[Vector2] = []
	for x in list:
		var e := x as Enemy
		if not is_instance_valid(e) or e.attack == null or e.data == null or e.health == null or e.health.is_dead():
			continue
		var id := e.get_instance_id()
		seen[id] = true
		bodies.append(e.global_position)
		var on := e.attack.state == EnemyAttack.State.WINDUP
		var o: Array = _open.get(id, [])
		if not o.is_empty() and (not on or o[8] != e.attack.windup_serial):
			_close(id, "s" if e.attack.state == EnemyAttack.State.RECOVER or on else "x")
		if on and not _open.has(id):
			var off := (e.global_position - here).abs()
			var kind := String(EnemyAttackData.Kind.find_key(e.attack.data.kind)).to_lower()
			_open[id] = [String(e.data.id), CrowdTally.tier(e), kind, _group(e), _wave(e), now(), roundi(e.global_position.distance_to(here)), int(off.x <= half.x and off.y <= half.y), e.attack.windup_serial]
		if on:
			live.append([e, CrowdTally.tier(e), _group(e)])
		if e.attack.is_shoot() and CrowdTally.tier(e) == "tr":
			_bowman(id, e, on)
	for id: int in _open.keys():
		if not seen.has(id):
			_close(id, "d")
	for id: int in _bow.keys():
		if not seen.has(id):
			_men["died"] += 1
			_men["died_ready"] += int(_bow[id][1])
			_men["died_never"] += int(not _bow[id][2])
			_bow.erase(id)
	_fly(here)
	_squads()
	_room.tick(now(), here, live, bodies, p)


func _bowman(id: int, e: Enemy, on: bool) -> void:
	if not _bow.has(id):
		_men["men"] += 1
		_bow[id] = [0, false, false]
	var waits := not on and e.attack.state == EnemyAttack.State.READY and e.attack.cooldown_left() <= 0.0 \
		and e.global_position.distance_to(_p.global_position) <= e.attack.data.trigger_range
	_men["sec"] += 1.0 / 60.0
	_men["ready_sec"] += float(waits) / 60.0
	_bow[id] = [_t, waits, bool(_bow[id][2]) or on]


func _close(id: int, how: String) -> void:
	var o: Array = _open[id]
	_open.erase(id)
	_tells.append("%s:%s:%s:%s:%s:%.2f:%.2f:%s:%d:%d" % [o[0], o[1], o[2], o[3], o[4], o[5], now(), how, o[6], o[7]])


func _fly(here: Vector2) -> void:
	for id: int in _shots.keys():
		var a := instance_from_id(id) as EnemyArrow
		if a == null or a.is_queued_for_deletion():
			_land(id)
			continue
		var d := a.global_position.distance_to(here)
		if d < _shots[id][4]:
			_shots[id][3] = now()
			_shots[id][4] = d


func _land(id: int) -> void:
	var o: Array = _shots[id]
	_shots.erase(id)
	if o[4] < INF:
		_arrows.append("%s:%s:%.2f:%.2f:%d" % [o[0], o[1], o[2], o[3], roundi(o[4])])


func _squads() -> void:
	var live := {}
	for s in GruntSquads._squads:
		if s.inside:
			live[s] = true
	for s: GruntSquads.Squad in live:
		if not _inside.has(s):
			_turns.append("%.2fi%d:%d" % [now(), _number(s), live.size()])
	for s: GruntSquads.Squad in _inside:
		if not live.has(s):
			_turns.append("%.2f%s%d:%d" % [now(), "o" if GruntSquads._squads.has(s) else "x", _number(s), live.size()])
	_inside = live


func _group(e: Enemy) -> String:
	if e.formation:
		return "f%d.%d" % [_number(e.formation), FormationLayout.group_of(e.formation.data, e.formation_slot) if e.formation.data else 0]
	var s := GruntSquads.squad_of(e.brain.id) if e.brain else null
	return "s%d" % _number(s) if s else "-"


func _number(x: RefCounted) -> int:
	var id := x.get_instance_id()
	if not _names.has(id):
		_names[id] = _names.size() + 1
	return _names[id]


static func _wave(e: Enemy) -> String:
	var sp := e.get_parent() as EnemySpawner
	return "w%d" % (maxi(sp.waves.index, 0) + 1) if sp and sp.waves else "-"


func finish(label: String, sd: int) -> void:
	for id: int in _open.keys():
		_close(id, "x")
	for id: int in _shots.keys():
		_land(id)
	_room.finish(label, sd, now())
	print("[crowd-tell] %s seed %d %s" % [label, sd, "|".join(_tells)])
	print("[crowd-arrow] %s seed %d %s" % [label, sd, "|".join(_arrows)])
	print("[crowd-turn] %s seed %d %s" % [label, sd, ",".join(_turns)])
	for k in ["sec", "ready_sec"]:
		_men[k] = snappedf(_men[k], 0.1)
	print("[crowd-bowmen] %s seed %d %s" % [label, sd, JSON.stringify(_men)])
