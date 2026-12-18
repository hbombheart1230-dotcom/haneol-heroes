class_name CastFreeze
extends RefCounted
## 기술 한 번 = 멈칫 한 번 (CastFreezeData). 순수 기록: 시각은 부르는 쪽이 넘긴다 (GameTime을 부르지 않는다 — 전역 클래스 고리).
## SkillFlow가 기술을 쓸 때 open, 기술이 끝나면 end. GameTime.stop이 allow로 길이를 받는다 (0 = 건너뜀).

## 열린 기술: 표 → [끝 ms, 멈춤 썼나]
static var _open := {}
static var _last := 0
## 평타 처리 중 (>0이면 멈춤을 그대로 둔다).
static var _basic := 0
## 미리 연 표 (시전 직전 멈칫, TapChain → FinisherBite.on_cast): 바로 이어지는 open이 같은 표를 쓴다.
static var _pending := 0


## 기술을 쓴다: 새 표. 이 기술이 끝날 때까지(안전 상한 window_s) 첫 멈춤만.
static func open(now_ms: int, d: CastFreezeData) -> int:
	if _pending and _open.has(_pending) and now_ms < int(_open[_pending][0]):
		var t := _pending
		_pending = 0
		return t
	_pending = 0
	_last += 1
	_open[_last] = [now_ms + int(d.window_s * 1000.0), false]
	return _last


## 기술이 끝남: tail_s 뒤에 닫는다.
## 시전 직전의 멈칫도 그 기술 몫으로: 표를 미리 열고, 다음 open이 이어받는다.
static func pre_open(now_ms: int, d: CastFreezeData) -> void:
	_pending = open(now_ms, d)


static func end(token: int, now_ms: int, d: CastFreezeData) -> void:
	if _open.has(token):
		_open[token][0] = mini(int(_open[token][0]), now_ms + int(d.tail_s * 1000.0))


## 평타 안에서 이어 나간 기술(4타 이어 치기 tap_chain)은 기술 규칙을 따른다: 기술 동안 평타 표시를 잠깐 내려 둔다.
static func suspend_basic() -> int:
	var was := _basic
	_basic = 0
	return was


static func resume_basic(was: int) -> void:
	_basic = was


static func basic_begin() -> void:
	_basic += 1


static func basic_end() -> void:
	_basic = maxi(_basic - 1, 0)


## 멈춤 길이: 열린 기술이 없거나 평타 중이면 그대로. 가장 최근 기술이 아직 멈추지 않았으면 cap_s까지, 이미 멈췄으면 0.
static func allow(now_ms: int, duration: float, d: CastFreezeData) -> float:
	if _basic > 0:
		return duration
	var token := 0
	for t in _open.keys():
		if now_ms >= int(_open[t][0]):
			_open.erase(t)
		elif t > token:
			token = t
	if token == 0:
		return duration
	if _open[token][1]:
		return 0.0
	_open[token][1] = true
	return minf(duration, d.cap_s)


## 지금 열린 가장 최근 기술 표 (없으면 0, 기록용).
static func current(now_ms: int) -> int:
	var token := 0
	for t in _open:
		if now_ms < int(_open[t][0]) and t > token:
			token = t
	return token


static func is_open(now_ms: int) -> bool:
	for t in _open:
		if now_ms < int(_open[t][0]):
			return true
	return false


static func reset() -> void:
	_open.clear()
	_pending = 0
	_basic = 0
