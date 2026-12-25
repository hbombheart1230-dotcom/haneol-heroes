class_name AttackTokens
extends RefCounted
## 공격권 (Doom 2016식): 동시에 덤비는 근접 적 수를 제한한다. 나머지는 둘레에서 맴돈다 (순수 로직).

static var _holders: Dictionary = {}
static var _started := -INF  # 마지막 졸병 예고가 시작된 판 시각


## 공격권 받기. 이미 가졌으면 true, 자리가 있으면 받고 true.
static func request(id: int, max_tokens: int) -> bool:
	if _holders.has(id):
		return true
	if _holders.size() >= max_tokens:
		return false
	_holders[id] = true
	return true


static func release(id: int) -> void:
	_holders.erase(id)


static func has(id: int) -> bool:
	return _holders.has(id)


static func count() -> int:
	return _holders.size()


## 졸병이 예고를 시작했다 (EnemyActions.on_windup).
static func note_start(now: float) -> void:
	_started = now


## 앞 졸병이 시작한 지 gap초 안인가 (시각이 되돌아갔으면 새 판).
static func too_soon(now: float, gap: float) -> bool:
	return gap > 0.0 and now >= _started and now - _started < gap


static func clear() -> void:
	_started = -INF
	_holders.clear()
