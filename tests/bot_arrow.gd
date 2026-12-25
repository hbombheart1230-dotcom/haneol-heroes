class_name BotArrow
extends RefCounted
## 날아오는 화살·탄을 보고 옆으로 비켜 선다 (봇 22 후보, 12-26 player_panel.md 29절, HH_BOT_ARROW=1. 비움 = 예전 그대로).
## 그 전 봇: 쏘는 적의 겨눔(예고)만 봤다 — 이미 떠난 화살은 코앞에 와도 못 본 것과 같아, 화살 피해가 서툰 손이나 능숙한 손이나 비슷했다.
## 이제: 화면에 보인 화살마다 제 반응(react·느린 꼬리·그때 상태)만큼 지나 알아채거나 놓치고(miss·crowd), 닿을 길이면 가까운 옆으로 걷는다.
##   화살이 닿기 전에 못 비킬 거리면 걷지 않는다 (제 짐작 walk_err만큼 틀린다). 내닫기는 안 쓴다. 모으는 중에는 안 비킨다.
## 새 값은 없다: 모두 그 사람이 이미 가진 눈과 걸음이다. 이김 수에 맞춘 값도 없다. 난수는 BotRng만.

const SPARE := 10.0  ## 닿는 폭보다 이만큼 더 비켜 선다 (px) [짐작]
const SOON := 1.2  ## 이보다 늦게 닿을 화살은 아직 신경 쓰지 않는다 (초) [짐작]

static var ON: bool = OS.get_environment("HH_BOT_ARROW") == "1"
static var c := {}
static var _info := {}  # 화살 인스턴스 id → {notice, missed, guess, stepped}
static var _n := 0


static func reset() -> void:
	c = {"seen": 0, "missed": 0, "threat": 0, "step": 0, "short": 0}
	_info.clear()
	_n = 0


## 순수: 화살이 이 자리에 닿나. 반환 = [닿을 길인가, 닿기까지 초, 길에서 옆으로 떨어진 px].
static func path(from: Vector2, dir: Vector2, speed: float, pos: Vector2, wide: float) -> Array:
	var rel := pos - from
	var along := rel.dot(dir)
	var off := absf(rel.dot(dir.orthogonal()))
	return [along > 0.0 and off < wide, maxf(along - wide, 0.0) / maxf(speed, 1.0), off]


## 순수: 비켜 서는 데 걸릴 초 (속도가 붙는 시간의 절반을 더한다).
static func need(off: float, wide: float, walk: float, accel: float) -> float:
	return maxf(wide + SPARE - off, 0.0) / maxf(walk, 1.0) + accel * 0.5


## 이 틱에 비켜 걸을 쪽. ZERO = 그럴 일 없음. seen = 알아챈 예고들 (그 안으로는 안 비킨다).
static func tick(bot: StageSim, list: Array, seen: Array, now: float) -> Vector2:
	var p := bot.player
	if p.walk_locked or bot.charge.holding():
		return Vector2.ZERO
	var host: Node = (list[0] as Node).get_parent() if not list.is_empty() else p.get_parent()
	var shots: Array = host.get_children().filter(func(n: Node) -> bool:
		return n is EnemyArrow and not n.is_queued_for_deletion() and not n.has_meta(BossPilsalAnswer.SHOT) \
				and FightSense.on_screen(bot.spawner, (n as Node2D).global_position) != 0)
	var best: EnemyArrow = null
	var soon := SOON
	for a: EnemyArrow in shots:
		var inf := _look(a, shots.size() + seen.size(), now)
		if bool(inf["missed"]) or now < float(inf["notice"]):
			continue
		var wide := (a.radius + a.player_radius) * float(inf["guess"]) + SPARE
		var w := path(a.global_position, a.direction, a.speed, p.global_position, wide)
		if not bool(w[0]) or float(w[1]) >= soon:
			continue
		if not inf.has("threat"):
			inf["threat"] = true
			c["threat"] += 1
		soon = w[1]
		best = a
	if best == null:
		return Vector2.ZERO
	var inf: Dictionary = _info[best.get_instance_id()]
	var wide := (best.radius + best.player_radius) * float(inf["guess"])
	var off := float(path(best.global_position, best.direction, best.speed, p.global_position, wide)[2])
	var walk := p.move_speed * p.press_walk_mult * float(inf["guess"])
	var out := SimDodge.side(best.direction, p.global_position - best.global_position)
	for dir: Vector2 in [out, -out]:
		var gap := off if dir == out else -off
		if need(gap, wide, walk, p.move_accel_time) > soon:
			continue
		var to := p.global_position + dir * (wide + SPARE - gap)
		if SimFloor.walkable(p, to) and not seen.any(func(x: Dictionary) -> bool: return (x["a"] as EnemyAttack).contains(to)):
			if not inf.has("stepped"):
				inf["stepped"] = true
				c["step"] += 1
			return dir
	if not inf.has("short"):
		inf["short"] = true
		c["short"] += 1
	return Vector2.ZERO


static func _look(a: EnemyArrow, crowd: int, now: float) -> Dictionary:
	var id := a.get_instance_id()
	if not _info.has(id):
		var serial := [_n]  # 보인 차례 (판 안에서 같은 값)
		_n += 1
		var d := BotRng.range_f(&"ar_react", serial, float(BotHands.P["react"][0]), float(BotHands.P["react"][1]))
		if BotHands.P.has("react_tail"):
			d = (d - float(BotHands.P["react_tail"]) * log(maxf(1.0 - BotRng.f(&"ar_tail", serial), 0.001))) * BotMood.react_mult(now)
		var e := float(BotHands.P.get("walk_err", 0.0))
		var miss := minf(BotEyes.miss_chance(BotHands.f("miss"), BotHands.f("crowd"), crowd) * BotMood.miss_mult(now), maxf(BotProfile.MISS_CAP, BotHands.f("miss")))
		_info[id] = {"notice": now + d, "missed": BotRng.f(&"ar_miss", serial) < miss, "guess": 1.0 + BotRng.range_f(&"ar_guess", serial, -e, e)}
		c["seen"] += 1
		c["missed"] += 1 if bool(_info[id]["missed"]) else 0
	return _info[id]
