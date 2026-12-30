class_name BotLiftCount
extends RefCounted
## 손의 셈만 한다 (12-26 아스트라 2차 4번): 걷고 싶던 틱이 아니라 진짜 손놀림으로. 봇이 고르는 데는 안 쓴다.
##  walk_lift 바로 앞 틱까지 진짜로 걷다가 떼어 친 톡
##  pair 1초 안에 잇단 톡, pair_walk 그 사이에 한 틱이라도 진짜로 걸은 것 (한 사람 손 기록의 셈과 같은 1초)
##  stand 걷고 싶은데 톡 때문에 이어서 선 번, stand_len 그 길이의 칸 (0.2·0.4·0.8·1.6초까지, 그보다 긺), stand_max 가장 긴 틱
##  flick_no 톡의 멈춤에 막힌 튕김 (이어서 막힌 틱은 한 번), flick_no_t 막힌 틱

const NEAR := 1.0
const BINS := [0.2, 0.4, 0.8, 1.6]
const DT := 1.0 / 60.0

static var c := {}
static var _walked := false
static var _steps := 0
static var _tap := -INF
static var _run := 0
static var _no := -INF


static func reset() -> void:
	c = {"walk_lift": 0, "pair": 0, "pair_walk": 0, "stand": 0, "stand_len": [0, 0, 0, 0, 0], "stand_max": 0, "flick_no": 0, "flick_no_t": 0}
	_walked = false
	_steps = 0
	_tap = -INF
	_run = 0
	_no = -INF


static func tap(now: float) -> void:
	c["walk_lift"] += 1 if _walked else 0
	if now - _tap <= NEAR:
		c["pair"] += 1
		c["pair_walk"] += 1 if _steps > 0 else 0
	_tap = now
	_steps = 0


## 틱의 맨 뒤: 이 틱에 진짜로 걸었나, 톡 때문에 못 걷고 섰나.
static func tick(walks: bool, stuck: bool) -> void:
	_walked = walks
	_steps += 1 if walks else 0
	if stuck:
		_run += 1
	else:
		_close()


static func _close() -> void:
	if _run == 0:
		return
	c["stand"] += 1
	c["stand_max"] = maxi(c["stand_max"], _run)
	c["stand_len"][bin(_run * DT)] += 1
	_run = 0


## 순수: 이 길이의 칸.
static func bin(sec: float) -> int:
	for i in BINS.size():
		if sec <= BINS[i] + 0.0001:
			return i
	return BINS.size()


static func blocked(now: float) -> void:
	if now <= _no:
		return  # 같은 틱에 여러 번 물었다
	c["flick_no_t"] += 1
	c["flick_no"] += 1 if now - _no > DT * 1.5 else 0
	_no = now


static func report() -> Dictionary:
	_close()
	return c.duplicate(true)
