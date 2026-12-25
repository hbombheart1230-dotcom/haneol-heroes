class_name CrowdRoom
extends RefCounted
## 박자 넷 이상이 함께 떠 있는 순간의 모습 (32, 메인 12-26): 어느 쪽에서 오나, 피할 빈 자리가 있나. CrowdBow가 매 틱 부른다, 게임은 읽기만.
##   [crowd-room] 겹침 하나씩, | 로 이음 = 시작:이어진 초:시작 때 빈 몫:그때 가장 가까운 빈 자리까지:이어지는 동안 가장 적은 빈 몫:그때 가장 가까운 빈 자리까지:몸도 없는 빈 몫:예고들
##     빈 몫 = 영웅 둘레 120 안 49자리 가운데 걸을 수 있고 어느 예고에도 안 드는 자리 (%). 빈 자리가 없으면 거리 -1. 대장의 바닥 자국(BossMark)은 안 본다.
##     예고들 = 급.활(1).묶음(/차례).방향(도).종류.영웅이 안에 있나(1), 를 , 로 이음. 급과 묶음은 [crowd-tell]과 같다.

const LIMIT := 4
const RINGS := [40.0, 80.0, 120.0]
const BODY := 40.0  # 적의 몸이 이 안이면 '몸도 없는 빈 자리'가 아니다
const SHOT := 26.0  # 화살 길의 반 너비

var _open := []
var _out: Array[String] = []


## live = 지금 떠 있는 예고 [적, 급, 묶음], bodies = 살아 있는 적의 자리.
func tick(now: float, here: Vector2, live: Array, bodies: Array[Vector2]) -> void:
	var beats := {}
	for x: Array in live:
		var shoot := (x[0] as Enemy).attack.is_shoot()
		beats[x[2] if shoot and String(x[2]).begins_with("f") else (x[0] as Enemy).get_instance_id()] = true
	if beats.size() < LIMIT:
		_close(now)
		return
	var r := room(here, live, bodies)
	if _open.is_empty():
		var parts: Array[String] = []
		for x: Array in live:
			var e := x[0] as Enemy
			parts.append("%s.%d.%s.%d.%d.%d" % [x[1], int(e.attack.is_shoot()), String(x[2]).replace(".", "/"), roundi(rad_to_deg((e.global_position - here).angle())), e.attack.data.kind, int(hits(e, here))])
		_open = [now, r[0], r[1], r[0], r[1], r[2], ",".join(parts)]
	elif r[0] < _open[3]:
		_open[3] = r[0]
		_open[4] = r[1]


## [빈 몫 %, 가장 가까운 빈 자리까지 (없으면 -1), 몸도 없는 빈 몫 %]
static func room(here: Vector2, live: Array, bodies: Array[Vector2]) -> Array:
	var free := 0
	var clear := 0
	var near := INF
	var n := 0
	for p in spots(here):
		n += 1
		if not GruntSquads._ground.is_empty() and not WalkArea.contains(GruntSquads._ground, p):
			continue
		if live.any(func(x: Array) -> bool: return hits(x[0], p)):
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
		_out.append("%.2f:%.2f:%d:%d:%d:%d:%d:%s" % [_open[0], now - _open[0], _open[1], _open[2], _open[3], _open[4], _open[5], _open[6]])
	_open = []


func finish(label: String, sd: int, now: float) -> void:
	_close(now)
	print("[crowd-room] %s seed %d %s" % [label, sd, "|".join(_out)])
