class_name RingSlots
extends RefCounted
## 영웅 둘레의 방향 자리 (12-25 "규칙없이 다 달려들어서"): 근접 졸병은 자기가 온 쪽에서 가까운 빈 자리를 하나 잡고 그 각도로 뛰어온다.
## 한 자리에 둘이 못 서고, 자리는 천천히 돌며, 안쪽(공격권)이 비면 칠 준비가 된 가장 가까운 하나가 들어간다.
## 엔진의 회피(NavigationServer2D 에이전트)를 안 쓴 까닭: 부딪힘만 피하고 둘레로 나눠 서지는 않으며, 물리 서버 박자에 답이 와서 같은 씨앗 시뮬이 어긋난다.

const ROW := 100  # 자리 번호 = 줄 × ROW + 칸
const FRESH := 0.1  # 이만큼(초) 안에 손든 적만 줄에 선 것으로 본다

static var _by_slot: Dictionary = {}  # 자리 번호 → 적
static var _by_id: Dictionary = {}  # 적 → 자리 번호
static var _wants: Dictionary = {}  # 들어가고 싶은 적 → [거리, 시각]
static var _inside: Dictionary = {}  # 공격권을 쥔 적 → 영웅에서 본 각


static func radius(slot: int, ai: EnemyAIData) -> float:
	return ai.hold_radius + ai.slot_row_gap * floorf(slot / float(ROW))


## 자리의 각: 줄마다 반 칸 어긋나고, 줄마다 반대로 천천히 돈다 (바깥 줄도 같은 걸음 빠르기).
static func angle(slot: int, ai: EnemyAIData, now: float) -> float:
	var row := floori(slot / float(ROW))
	var n := ai.slot_counts[row]
	return TAU * (slot % ROW + 0.5 * (row % 2)) / n + (1.0 if row % 2 == 0 else -1.0) * now * ai.slot_walk / radius(slot, ai)


static func point(slot: int, ai: EnemyAIData, now: float, center: Vector2) -> Vector2:
	return center + Vector2.from_angle(angle(slot, ai, now)) * radius(slot, ai)


## 자리까지의 값: 영웅 둘레로 돌아가야 하는 길이 + 바깥 줄일수록 더. INF = 못 가는 자리 (걸을 곳 밖).
static func cost(slot: int, ai: EnemyAIData, now: float, center: Vector2, me: Vector2, ground: PackedVector2Array) -> float:
	if not WalkArea.contains(ground, point(slot, ai, now, center)):
		return INF
	return absf(angle_difference((me - center).angle(), angle(slot, ai, now))) * ai.hold_radius + floorf(slot / float(ROW)) * ai.slot_row_cost


static func of(id: int) -> int:
	return _by_id.get(id, -1)


## 가장 싼 빈 자리를 잡는다. 이미 있으면 slot_keep보다 더 싼 자리가 있을 때만 옮긴다 (들락거리지 않게). 자리가 없으면 -1.
static func take(id: int, ai: EnemyAIData, now: float, center: Vector2, me: Vector2, ground: PackedVector2Array) -> int:
	var mine := of(id)
	var best := mine
	var low := cost(mine, ai, now, center, me, ground) - ai.slot_keep if mine >= 0 else INF
	if is_inf(low):
		best = -1
	for row in ai.slot_counts.size():
		for i in ai.slot_counts[row]:
			var slot := row * ROW + i
			if _by_slot.has(slot):
				continue
			var c := cost(slot, ai, now, center, me, ground)
			if c < low:
				low = c
				best = slot
	if best != mine:
		leave(id)
		if best >= 0:
			_by_slot[best] = id
			_by_id[id] = best
	return best


static func leave(id: int) -> void:
	_by_slot.erase(of(id))
	_by_id.erase(id)


## 안으로 들어가도 되나: 그 방향에 먼저 든 적이 없고, 손든 적 가운데 내가 가장 가까울 때.
static func my_turn(id: int, ai: EnemyAIData, now: float, dist: float, ang: float) -> bool:
	for o: int in _inside:
		if o != id and absf(angle_difference(ang, _inside[o])) < deg_to_rad(ai.front_apart_deg):
			_wants.erase(id)
			return false
	_wants[id] = [dist, now]
	for o: int in _wants:
		var w: Array = _wants[o]
		if o != id and absf(now - float(w[1])) <= FRESH and float(w[0]) < dist:
			return false
	return true


static func enter(id: int, ang: float) -> void:
	_wants.erase(id)
	_inside[id] = ang
	leave(id)


static func step_out(id: int) -> void:
	_inside.erase(id)


static func forget(id: int) -> void:
	leave(id)
	_wants.erase(id)
	_inside.erase(id)


static func clear() -> void:
	for d: Dictionary in [_by_slot, _by_id, _wants, _inside]:
		d.clear()


## 자리로 가는 걸음 (길이 ≤ 1): 멀리서는 그 각도로 곧장, 영웅 건너편이면 둘레를 따라 돌아서. 닿으면 자리가 도는 만큼만 걷는다.
static func walk(slot: int, ai: EnemyAIData, now: float, center: Vector2, me: Vector2) -> Vector2:
	var goal := point(slot, ai, now, center) - me
	var out := me - center
	var r := out.length()
	var turn := angle_difference(out.angle(), angle(slot, ai, now))
	var way := goal / maxf(goal.length(), ai.slot_arrive)
	if r > 1.0 and absf(turn) > ai.slot_round and r < radius(slot, ai) + ai.slot_row_gap:
		way = (out.orthogonal() * -signf(turn) / r + out / r * clampf((radius(slot, ai) - r) / ai.hold_band, -1.0, 1.0)).limit_length(1.0)
	if r > 1.0:  # 뒷걸음은 천천히 (겁먹은 듯 보이지 않게)
		var back := way.dot(out / r)
		way -= out / r * maxf(back - ai.rest_back_k, 0.0)
	return way
