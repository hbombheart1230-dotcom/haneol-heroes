class_name BotWindow
extends RefCounted
## 피할 틈 셈 (12-27, player_panel.md 37절): 예고가 화면에 보인 때부터 칠 때까지, 내닫기가 실제로 될 수 있던 시간. 읽기만 한다 (움직임도 난수도 안 바꾼다).
##  free = 손과 칸이 비어 내닫을 수 있던 시간 (알아챘든 아니든) · act = 그 가운데 봇이 이미 알아챈 시간 · first = 보인 때부터 처음 될 때까지 (못 됐으면 -1)
##  free가 NEED보다 짧으면 바로 알아채도 못 피한다 · free는 되는데 act가 짧으면 알아채기가 늦었다 · 둘 다 되면 판단이나 때 맞추기다.
## 닿는 공격(돌진·찌르기·내려치기·부채·충격)만: 쏘는 것은 예고가 끝난 뒤에 날아와 틈을 이렇게 못 잰다.
## [bot] 줄 window = {tell: 맞을 자리에 든 예고의 합, block: 못 내닫던 까닭(초), full: 가득 찬 채 맞은 [모두, 적의 공격], hits: 맞을 때마다 한 줄}

const NEED := 0.1  ## 튕기는 손짓 하나의 길이 (TouchMoveInput.flick_window와 같은 값)

static var c := {}
static var _last := -INF


static func reset() -> void:
	c = {"tell": {"n": 0, "see": 0.0, "free": 0.0, "act": 0.0, "no_free": 0, "no_act": 0, "late": 0.0}, "block": {}, "full": [0, 0], "hits": []}
	_last = -INF


## 지금 못 내닫는 까닭. 빈 글이면 된다.
static func block(p: Player, now: float) -> String:
	if not p.dash.can_consume():
		return "칸"
	if p.hinder.locked() or p.knock.active() or p.hinder.blast.pushing():
		return "몸"
	if BotLift.charging():
		return "모으기"
	if BotLift.tap_pause(now) and not BotPace.flick_free(BotLift._tap_end, now):
		return "톡"
	return "손" if (BotLift.away(now) and not BotLift.tap_pause(now)) or BotLift._just_flicked() else ""


## 틱마다, 눈(BotEyes.update) 바로 뒤.
static func tick(p: Player, now: float) -> void:
	if c.is_empty():
		reset()
	var dt := clampf(now - _last, 0.0, 0.1)
	_last = now
	var why := block(p, now)
	for a: EnemyAttack in BotEyes._info.keys():
		if a.state != EnemyAttack.State.WINDUP or a.is_shoot():
			continue
		var inf: Dictionary = BotEyes._info[a]
		var w: Dictionary = inf.get_or_add("win", {"free": 0.0, "act": 0.0, "first": -1.0, "in": false, "block": {}})
		w["in"] = bool(w["in"]) or a.contains(p.global_position)
		if why != "":
			w["block"][why] = float(w["block"].get(why, 0.0)) + dt
			continue
		w["free"] += dt
		if float(w["first"]) < 0.0:
			w["first"] = now - float(inf["seen"])
		if now >= float(inf["notice"]) and not bool(inf["missed"]):
			w["act"] += dt


## 예고가 끝난 때 (BotEyes가 지우기 바로 전). 한 번이라도 맞을 자리에 있었던 예고만 센다.
static func ended(inf: Dictionary, now: float) -> void:
	var w: Dictionary = inf.get("win", {})
	if w.is_empty() or not bool(w["in"]):
		return
	var t: Dictionary = c["tell"]
	t["n"] += 1
	t["see"] += now - float(inf["seen"])
	t["free"] += w["free"]
	t["act"] += w["act"]
	t["late"] += minf(maxf(float(inf["notice"]), float(inf["seen"])), now) - float(inf["seen"]) if not bool(inf["missed"]) else now - float(inf["seen"])
	t["no_free"] += 1 if float(w["free"]) < NEED else 0
	t["no_act"] += 1 if float(w["act"]) < NEED else 0
	for k: String in w["block"]:
		c["block"][k] = float(c["block"].get(k, 0.0)) + float(w["block"][k])


## 순수: 맞은 한 번의 갈래.
static func kind(free: float, act: float) -> String:
	return "틈없음" if free < NEED else ("늦음" if act < NEED else "판단")


## 맞은 순간 (BotHitWhy). 줄 = [때, 물결, 공격, 까닭, 갈래, 보인 초, 처음 될 때까지, free, act, 칸, 가득, 피해]
static func on_hit(p: Player, wave: String, inf: Dictionary, why: String, foe: bool, amount: int, at: float) -> void:
	if c.is_empty():
		reset()
	var full := p.dash.is_full()
	c["full"][0] += 1 if full else 0
	c["full"][1] += 1 if full and foe else 0
	var w: Dictionary = inf.get("win", {})
	var got := not w.is_empty()
	(c["hits"] as Array).append([snappedf(EnemyAttack.now_sec(), 0.01), wave, String(inf.get("name", "-")), why, kind(w["free"], w["act"]) if got else "-",
		snappedf(at - float(inf["seen"]), 0.01) if got else -1.0, snappedf(w["first"], 0.01) if got else -1.0,
		snappedf(w["free"], 0.01) if got else -1.0, snappedf(w["act"], 0.01) if got else -1.0, p.dash.charges, p.dash.max_charges, amount, inf.get("skip", {})])
