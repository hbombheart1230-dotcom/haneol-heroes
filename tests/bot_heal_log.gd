class_name BotHealLog
extends RefCounted
## 회복을 왜 못 챙겼나 (12-24): 읽기만 한다 — 봇 11·12·13 모두 같은 칸 ([bot] 줄 heal_log). 물결("w")·대장전("b")을 따로.
##  need     잃은 체력이 보통 탕약(25%)만큼 되는 초 = 사람이면 회복을 바랄 초
##  why      그 초를 가른 것: "보이나 + 까닭". v = 화면에 항아리·탕약이 보임, n = 안 보임.
##           go 가는 중 · dodge 피하는 틱 · floor 장판·고리에서 나가는 틱 · answer 필살 답 푸는 중 · ring 고리 밖에서 기다림 · hold 서서 예고를 기다림 ·
##           rest 봇 12의 쉼 8초 · high 봇 12의 문턱(LOW)보다 체력이 많음 · idle 막는 것이 없는데 안 감
##  jar/drop/drink  깨진 항아리 · 떨어진 탕약 · 마신 탕약, waste 넘쳐 버린 회복, near 보이는 항아리·탕약이 있던 초
##  rally    되찾기 (광개토만): [남겨 준 몫, 돌려받은 몫], guard 막기로 막은 수

static var c := {}
static var _pool := 0.0
static var _guard := 0
static var _seg := "w"
static var _p: Player


static func reset() -> void:
	c = {}
	for s in ["w", "b"]:
		c[s] = {"s": 0.0, "need": 0.0, "near": 0.0, "why": {}, "jar": 0, "drop": 0, "drink": 0, "waste": 0, "rally": [0.0, 0.0], "guard": 0}
	_pool = 0.0
	_guard = -1
	_seg = "w"
	_p = null


static func _bind(bot: Object, p: Player) -> void:
	_p = p
	var f := BotPotion._field(bot, p)
	if f != null and f.has_signal(&"broken"):
		f.connect(&"broken", func(_at: Vector2, dropped: bool) -> void:
			c[_seg]["jar"] += 1
			c[_seg]["drop"] += 1 if dropped else 0)
		f.connect(&"potion_taken", func(_at: Vector2, _n: int) -> void: c[_seg]["drink"] += 1)
	p.health.healed.connect(func(_e: Node, _t: int, amount: int, inc: int, mult: float, applied: int) -> void:
		c[_seg]["waste"] += maxi(roundi((amount + inc) * mult) - applied, 0))


## 순수: 까닭 하나 (앞의 것이 먼저).
static func why(going: bool, act: String, hz: bool, solving: bool, ring: bool, resting: bool, high: bool) -> String:
	if going:
		return "go"
	if act in ["walk", "dash"]:
		return "dodge"
	if hz:
		return "floor"
	if solving:
		return "answer"
	if ring:
		return "ring"
	if act == "hold":
		return "hold"
	if high:
		return "high"
	return "rest" if resting else "idle"


## BotDecision 매 틱. going = 이 틱 회복하러 갔다, hz = 그 앞의 장판 피하기.
static func tick(bot: Object, p: Player, boss: Enemy, act: String, hz: bool, going: bool, now: float) -> void:
	if c.is_empty():
		reset()
	if _p != p:
		_bind(bot, p)
	_seg = "b" if boss else "w"
	var d: Dictionary = c[_seg]
	d["s"] += BotDecision.DT
	if p.hero and p.hero.rally:
		d["rally"][0] += maxf(p.rally.pool - _pool, 0.0)
		d["rally"][1] += maxf(_pool - p.rally.pool, 0.0) if p.rally.left > 0.0 else 0.0
		_pool = p.rally.pool
	var g := p.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard
	var left := g.remaining() if g else 0
	d["guard"] += maxi(_guard - left, 0) if _guard >= 0 else 0
	_guard = left
	var f := BotPotion._field(bot, p)
	if f == null or f.get(&"data") == null:
		return
	var view := BotHeal.view_of(p)
	var vis := false
	for j: Vector2 in f.get(&"jars"):
		vis = vis or view.has_point(j)
	for q: Dictionary in f.get(&"potions"):
		vis = vis or view.has_point(q["pos"])
	d["near"] += BotDecision.DT if vis else 0.0
	var ratio := float(p.health.current) / maxf(float(p.health.max), 1.0)
	if ratio > 1.0 - BotHeal.common_heal(f.get(&"data")):
		return
	d["need"] += BotDecision.DT
	var k := ("v:" if vis else "n:") + why(going, act, hz, BotAnswer.solving, BotFloorSee.keep_out, now < BotPotion._rest_until,
		not BotHeal.on() and ratio > float(BotHands.P.get("potion_low", BotPotion.LOW)))
	d["why"][k] = float(d["why"].get(k, 0.0)) + BotDecision.DT


static func report() -> Dictionary:
	var out := c.duplicate(true)
	for s: String in out:
		for k: String in ["s", "need", "near"]:
			out[s][k] = snappedf(float(out[s][k]), 0.1)
		for k: String in out[s]["why"]:
			out[s]["why"][k] = snappedf(float(out[s]["why"][k]), 0.1)
		out[s]["rally"] = [snappedf(float(out[s]["rally"][0]), 0.1), snappedf(float(out[s]["rally"][1]), 0.1)]
	return out
