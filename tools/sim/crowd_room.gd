class_name CrowdRoom
extends RefCounted
## 박자 넷 이상이 함께 떠 있는 순간의 모습 (32, 메인 12-26): 어느 쪽에서 오나, 피할 빈 자리가 있나. CrowdBow가 매 틱 부른다, 게임은 읽기만.
##   [crowd-room] 겹침 하나씩, | 로 이음 = 시작:이어진 초:시작 때 빈 몫:그때 가장 가까운 빈 자리까지:이어지는 동안 가장 적은 빈 몫:그때 가장 가까운 빈 자리까지:몸도 없는 빈 몫:틱:120 안 빈 자리 없는 틱:내닫기로도 못 빠지는 틱:둘 다인 틱:120 안에 없고 내닫기가 비었거나 못 빠지는 틱:예고들
##     빈 몫 = 영웅 둘레 120 안 49자리 가운데 걸을 수 있고 어느 예고에도 안 드는 자리 (%). 빈 자리가 없으면 거리 -1.
##     적장의 바닥 자국(BossMark)과 무대 장치(StepGuard)도 예고로 본다. 내닫기로 빠지는가 = BossMark.leaves_way (24방향의 끝 자리). 날아오는 화살은 안 본다.
##     예고들 = 급.활(1).묶음(/차례).방향(도).종류.영웅이 안에 있나(1), 를 , 로 이음. 급과 묶음은 [crowd-tell]과 같다.

const LIMIT := 4
const RINGS := [40.0, 80.0, 120.0]
const BODY := 40.0  # 적의 몸이 이 안이면 '몸도 없는 빈 자리'가 아니다
const SHOT := 26.0  # 화살 길의 반 너비

var _open := []
var _out: Array[String] = []


## live = 지금 떠 있는 예고 [적, 급, 묶음], bodies = 살아 있는 적의 자리.
func tick(now: float, here: Vector2, live: Array, bodies: Array[Vector2], p: Player = null) -> void:
	var beats := {}
	for x: Array in live:
		var shoot := (x[0] as Enemy).attack.is_shoot()
		beats[x[2] if shoot and String(x[2]).begins_with("f") else (x[0] as Enemy).get_instance_id()] = true
	if beats.size() < LIMIT:
		_close(now)
		return
	var r := room(here, live, bodies, floors(live, p))
	if _open.is_empty():
		var parts: Array[String] = []
		for x: Array in live:
			var e := x[0] as Enemy
			parts.append("%s.%d.%s.%d.%d.%d" % [x[1], int(e.attack.is_shoot()), String(x[2]).replace(".", "/"), roundi(rad_to_deg((e.global_position - here).angle())), e.attack.data.kind, int(hits(e, here))])
		_open = [now, r[0], r[1], r[0], r[1], r[2], ",".join(parts), [0, 0, 0, 0, 0]]
	elif r[0] < _open[3]:
		_open[3] = r[0]
		_open[4] = r[1]
	var shut: bool = r[1] < 0
	var way := BossMark.leaves_way((live[0][0] as Enemy).attack, [], p, (live[0][0] as Enemy).get_parent() as EnemySpawner)
	var empty := p != null and p.dash != null and not p.dash.can_consume()
	var n: Array = _open[7]
	for x: Array in [[0, true], [1, shut], [2, not way], [3, shut and not way], [4, shut and (empty or not way)]]:
		n[x[0]] += int(x[1])


## 예고 말고 바닥의 위험: 아직 안 터진 적장의 자국과 무대 장치. 자리 하나를 받아 위험하면 참인 물음들.
static func floors(live: Array, p: Player) -> Array[Callable]:
	var out: Array[Callable] = []
	for sp in live.map(func(x: Array) -> Node: return (x[0] as Enemy).get_parent()).slice(0, 1):
		for c in sp.get_children():
			if c is BossMark and (c as BossMark).shown_warning():
				out.append((c as BossMark).contains)
	if p and p.is_inside_tree():
		var list := p.get_tree().get_nodes_in_group(StepGuard.GROUP)
		out.append(func(at: Vector2) -> bool: return StepGuard.danger_at(list, at, 0.0) or BossMark._armed_at(list, at))
	return out


## [빈 몫 %, 가장 가까운 빈 자리까지 (없으면 -1), 몸도 없는 빈 몫 %]
static func room(here: Vector2, live: Array, bodies: Array[Vector2], more: Array[Callable] = []) -> Array:
	var free := 0
	var clear := 0
	var near := INF
	var n := 0
	for p in spots(here):
		n += 1
		if not GruntSquads._ground.is_empty() and not WalkArea.contains(GruntSquads._ground, p):
			continue
		if live.any(func(x: Array) -> bool: return hits(x[0], p)) or more.any(func(f: Callable) -> bool: return f.call(p)):
			continue
		free += 1
		near = minf(near, p.distance_to(here))
		clear += int(not bodies.any(func(b: Vector2) -> bool: return b.distance_to(p) < BODY))
	return [roundi(100.0 * free / n), roundi(near) if free > 0 else -1, roundi(100.0 * clear / n)]


static func spots(here: Vector2) -> PackedVector2Array:
	var all := PackedVector2Array([here])
	for r: float in RINGS:
		for i in 16:
			all.append(here + Vector2.from_angle(TAU * i / 16.0) * r)
	return all


## 이 예고가 끝나면 p가 맞나. 쏘기는 쏘는 이에서 겨눈 자리 쪽으로 뻗은 길.
static func hits(e: Enemy, p: Vector2) -> bool:
	if not e.attack.is_shoot():
		return e.attack.contains(p)
	var dir := (e.attack.target_point - e.global_position).normalized()
	var off := p - e.global_position
	return off.dot(dir) > 0.0 and absf(off.dot(dir.orthogonal())) <= SHOT


func _close(now: float) -> void:
	if not _open.is_empty():
		_out.append("%.2f:%.2f:%d:%d:%d:%d:%d:%s:%s" % [_open[0], now - _open[0], _open[1], _open[2], _open[3], _open[4], _open[5], "%d:%d:%d:%d:%d" % _open[7], _open[6]])
	_open = []


func finish(label: String, sd: int, now: float) -> void:
	_close(now)
	print("[crowd-room] %s seed %d %s" % [label, sd, "|".join(_out)])
