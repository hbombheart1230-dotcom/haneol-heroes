class_name BotMood
extends RefCounted
## 봇 12 (설계 검토 F1·F3·F4): 한 사람의 그때그때 상태 — 맞은 직후, 몰렸을 때, 오래 싸웠을 때, 그날 컨디션.
## 봇 12 칸(BotPersona)이 없는 이름 붙은 손은 모든 값이 1·0·그대로다 (예전 결과가 바뀌지 않는다 — 시험이 지킨다).
## 자리: 반응 (BotEyes) · 놓침 (BotEyes) · 겁먹은 내닫기와 내닫는 때 (BotDecision._dodge) · 내닫아 치기 (tick).

const HIT_REACT_S := 1.0
const HIT_REACT := 1.15
const HIT_MISS_S := 1.5
const HIT_MISS := 2.0
const HIT_PANIC := 0.15
const LOW_HP := 0.4
const SWING := 0.5

static var _t0 := 0.0
static var _hp := -1.0
static var _hit_at := -100.0
static var _day := 1.0
static var _base_atk := ""
static var c := {}


static func reset(now: float = 0.0) -> void:
	_t0 = now
	_hp = -1.0
	_hit_at = -100.0
	_base_atk = ""
	_day = 1.0 + float(BotHands.P.get("day_sd", 0.0)) * BotRng.n(&"day", [])
	c = {"hits": 0, "low_s": 0.0, "rush_s": 0.0, "shy_s": 0.0, "day": snappedf(_day, 0.001)}


static func on() -> bool:
	return BotHands.P.has("mood_t")


## 순수: 반응 곱 — 컨디션 × 피로 (분마다) × 맞은 직후.
static func react_mult_of(day: float, fatigue: float, minutes: float, since_hit: float) -> float:
	return day * (1.0 + fatigue * maxf(minutes, 0.0)) * (HIT_REACT if since_hit < HIT_REACT_S else 1.0)


## 순수: 몰렸을 때 (체력 LOW_HP 아래)의 내닫아 치기 — t가 SWING 넘으면 마구, −SWING 아래면 안 함, 그 사이는 그대로.
static func atk_of(base: String, hp_ratio: float, t: float) -> String:
	if hp_ratio >= LOW_HP:
		return base
	return "spam" if t > SWING else ("off" if t < -SWING else base)


static func react_mult(now: float) -> float:
	return react_mult_of(_day, float(BotHands.P["fatigue"]), (now - _t0) / 60.0, now - _hit_at) if on() else 1.0


static func miss_mult(now: float) -> float:
	return HIT_MISS if on() and now - _hit_at < HIT_MISS_S else 1.0


static func panic_add(now: float) -> float:
	return HIT_PANIC if on() and now - _hit_at < HIT_REACT_S else 0.0


## 한 틱: 맞았는지 보고, 몰렸으면 내닫아 치기 버릇을 바꾼다.
static func tick(bot: BossSim, now: float) -> void:
	if not on() or bot.player.health == null:
		return
	var h := bot.player.health
	if _hp >= 0.0 and float(h.current) < _hp:
		_hit_at = now
		c["hits"] += 1
	_hp = float(h.current)
	if _base_atk == "":
		_base_atk = BotHands.s("dash_atk")
	var ratio := _hp / maxf(float(h.max), 1.0)
	var a := atk_of(_base_atk, ratio, float(BotHands.P["mood_t"]))
	bot.dash_attack = a != "off"
	bot.dash_spam = a == "spam"
	if ratio < LOW_HP:
		c["low_s"] += BotDecision.DT
		if a != _base_atk:
			c["rush_s" if a == "spam" else "shy_s"] += BotDecision.DT


static func stats() -> Dictionary:
	return c.duplicate()
