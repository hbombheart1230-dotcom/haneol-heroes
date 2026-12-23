class_name BotCounterHold
extends RefCounted
## 손 봇 11판 (12-24): 시마즈 '참았다가 받아쳐라' (돌진 반격 답, PilsalCounterAnswer). 답을 아는 손만:
##  - 박자 띠(시마즈 → 영웅, 먹이 차오름)가 보이면 그 손의 react 뒤부터 손을 뗀다 (탭·모으기 없음) — 게임은 띠가 다 차기 직전의 손놀림을 '서둘렀다'로 본다
##    (보통 0.2초, 어려움·지옥 0.4초 — 봇은 그 길이를 읽지 않고 띠가 보이는 동안 내내 참는다).
##  - 띠가 다 찬 뒤에만 반격한다 (누르기까지는 그 손의 counter_delay — 때 오차). 어려움의 페인트는 띠가 중간에 멎으니 거기엔 안 낸다.
## 모르는 손은 예전 그대로 (창이 열리면 곧장 반격 → 어려움에서는 속는다). 띠가 찰지 멎을지는 차오른 만큼만 본다: '다 찼다'는 찬 뒤에야 안다.

const ON := &"pilsal_counter_on"
const FILL_FROM := &"pilsal_counter_fill_from"
const FILL_TO := &"pilsal_counter_fill_to"
const FILL_STOP := &"pilsal_counter_fill_stop"

static var _from := -INF
static var _see_at := INF
static var _n := 0
static var c := {}


static func reset() -> void:
	c = {"bands": 0, "held_s": 0.0}
	_from = -INF
	_see_at = INF
	_n = 0


## 순수: 띠가 다 찼나 (다 차는 띠이고, 다 차는 때가 지났다).
static func full(now: float, to: float, stop: float) -> bool:
	return stop >= 1.0 and now >= to


static func _knows(boss: Enemy) -> bool:
	return boss != null and is_instance_valid(boss) and boss.has_meta(ON) and boss.has_meta(FILL_FROM) and BotAnswer._open and BotAnswer._knows_now


## 이 틱 손을 떼는가 (탭·모으기 없음). 매 틱 한 번 (BotDecision).
static func hold(boss: Enemy, now: float) -> bool:
	if c.is_empty():
		reset()
	if not _knows(boss):
		return false
	var from := float(boss.get_meta(FILL_FROM))
	if from != _from:  # 새 띠 (다리마다 하나)
		_from = from
		_n += 1
		c["bands"] += 1
		var re: Array = BotAnswerMove._react()
		_see_at = from + BotRng.range_f(&"hold_react", [_n], float(re[0]), float(re[1]))
	if now < _see_at:
		return false
	c["held_s"] += BotDecision.DT
	return true


## 이 틱 반격을 내도 되는가: 아는 손은 띠가 다 찬 뒤에만.
static func may_counter(boss: Enemy, now: float) -> bool:
	if not _knows(boss):
		return true
	return full(now, float(boss.get_meta(FILL_TO, INF)), float(boss.get_meta(FILL_STOP, 1.0)))
