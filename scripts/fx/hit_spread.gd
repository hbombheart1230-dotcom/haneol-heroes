class_name HitSpread
extends RefCounted
## 여럿을 한꺼번에 때린 틀의 먹 방울·입자를 나눠 낸다 (메인 12-23): 적 열둘이면 한 물리 틀에 그림 만들기만 1.5ms가 몰렸다.
## 피해·판정·멈칫·맞은 자리 섬광·숫자·소리는 그 틀 그대로 — 여기 오는 것은 먹 방울(KillFx.drops)과 맞음 입자(vfx_hit)뿐이다.
## 물리 틀에 모은 것을 같은 그리기 틀의 Feedback._process가 낸다 (늦지 않음): 겨눈 적 하나와 영웅에게 가까운 NEAR은 바로,
## 나머지는 다음 두 틀에 반씩. 맞은 적이 1 + NEAR 안이면 모두 바로라 예전과 같다. Feedback이 없으면(시험·시뮬) 부른 자리에서 바로.

const NEAR := 3
const LATER := 2

static var on := true  ## 끄면 예전처럼 부른 자리에서 바로 (재기·견줌)
static var _now: Dictionary = {}  # 적 id → [맞은 자리, [할 일 ...]]
static var _late: Array[Array] = []  # 앞으로의 그리기 틀마다 할 일


## en이 맞아서 낼 그림 하나. en이 없으면 바로.
static func put(en: Node2D, job: Callable) -> void:
	if not on or en == null or Feedback.instance == null:
		job.call()
		return
	var id := en.get_instance_id()
	var got: Variant = _now.get(id)
	if got == null:
		_now[id] = [en.global_position, [job]]
	else:
		got[1].append(job)


## 그리기 틀마다 한 번 (Feedback._process).
static func flush(p: Player) -> void:
	if not _late.is_empty():
		_run(_late.pop_front())
	if _now.is_empty():
		return
	var hits := _now.values()
	_now = {}
	if hits.size() > 1 + NEAR and p:
		var order := order_of(hits.map(func(h: Array) -> Vector2: return h[0]), p.global_position, RangedAim.ref_dir(p))
		while _late.size() < LATER:
			_late.append([])
		for i: int in order.slice(1 + NEAR):  # 덜 찬 틀에: 매 틀 맞는 기술(낙뢰)은 앞에서 미룬 것이 이미 있다
			(_late[0] if _late[0].size() <= _late[1].size() else _late[1]).append_array(hits[i][1])
		hits = order.slice(0, 1 + NEAR).map(func(i: int) -> Array: return hits[i])
	for h: Array in hits:
		_run(h[1])


## 순수: 낼 차례 (번호). 첫째 = 겨눈 적 (영웅이 보는 앞쪽을 두 배로 치는 거리), 그 뒤는 영웅에게 가까운 차례.
static func order_of(at: Array, from: Vector2, ref: Vector2) -> Array:
	var near: Array[Vector2] = []  # (거리², 번호): 엔진 정렬로 (비교 함수를 부르지 않게)
	var aimed := 0
	var best := INF
	for i in at.size():
		near.append(Vector2(from.distance_squared_to(at[i]), i))
		var s := RangedAim.score(at[i] - from, ref, 2.0)
		if s < best:
			best = s
			aimed = i
	near.sort()
	var ids := near.map(func(v: Vector2) -> int: return int(v.y))
	ids.erase(aimed)
	ids.push_front(aimed)
	return ids


static func clear() -> void:
	_now = {}
	_late.clear()


static func _run(jobs: Array) -> void:
	for j: Callable in jobs:
		if j.is_valid():
			j.call()
