class_name BotEliteStorm
extends RefCounted
## 봇 23 후보 (12-26, HH_BOT_STORM=1): 제자리 4번(순신 칼바람)을 대장 없는 물결의 정예에게도 대장에게 쓰듯 쓴다.
## 그 전 봇: 우두머리 규칙(SimCharge._head: 칼끝 안에 들면 다 모아 쓴다)은 bot.aim이 있어야 도는데 물결에서는 늘 비어 있어, 정예 곁의 칼바람은 우연뿐이었다
##   (판당 4번 59번 가운데 12번. 정예가 칼끝 안이고 4번이 차 있는데 안 쓴 틈이 판당 12번, 한 틈에 1.4초쯤 — 48판).
## 이제: 가까운 정예가 칼끝 안에 들면 그 사람의 예고 반응(react) 뒤에 떠올려 aim으로 준다. 거리·모으는 길이·위험하면 놓기는 대장에게 쓰는 규칙 그대로.
## 새 숫자는 없다. 대장에게 쓸 때도 '떠올리지 못하는 몫'은 따로 없으므로 여기도 두지 않는다 (사람 자료 없음): 늦어서 놓치는 틈만 생긴다.

static var ON: bool = OS.get_environment("HH_BOT_STORM") == "1"
static var c := {}
static var _in := false
static var _see := INF


static func reset() -> void:
	c = {"chance": 0, "seen": 0}
	_in = false
	_see = INF


## 물결에서 4번이 겨눌 정예 (없으면 null = 예전 규칙).
static func aim(bot: StageSim, list: Array, now: float) -> Enemy:
	if not ON or bot.caster == null or bot.caster.kit == null:
		return null
	if c.is_empty():
		reset()
	var e := nearest_elite(list, bot.player.global_position, SimCharge.close_reach(bot.caster))
	if e == null:
		_in = false
		return null
	if not _in:
		_in = true
		c["chance"] += 1
		var re: Array = BotHands.P["react"]
		_see = now + BotRng.range_f(&"storm_react", [int(c["chance"])], float(re[0]), float(re[1]))
	if now < _see:
		return null
	if _see > -INF:
		c["seen"] += 1
		_see = -INF
	return e


## 칼끝 안의 가장 가까운 산 정예.
static func nearest_elite(list: Array, at: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var low := reach
	for e: Enemy in list:
		if is_instance_valid(e) and e.data != null and e.data.is_elite and e.health and not e.health.is_dead() and e.global_position.distance_to(at) <= low:
			low = e.global_position.distance_to(at)
			best = e
	return best
