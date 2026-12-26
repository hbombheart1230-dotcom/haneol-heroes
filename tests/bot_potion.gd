class_name BotPotion
extends RefCounted
## 손 봇 (12-24 메인, 전장 재기): 탕약 먹기. 사용자는 한 판에 60~90을 탕약으로 회복한다 — 봇은 지금까지 항아리를 지나가다 깨질 때만 먹었다.
## 체력이 LOW 아래이고 지금 피할 예고가 없을 때 (BotDecision이 그때만 부른다):
##  1. 떨어져 있는 탕약이 NEAR 안에 보이면 걸어가 먹는다 (닿으면 게임이 먹인다).
##  2. 없으면 NEAR 안의 항아리로 걸어가, DASH_IN 안에서 내닫기로 깨뜨린다 (게임: 내닫기가 스치면 깨짐). 내닫기가 없으면 붙어서 평타가 깨게 둔다.
## 대장이 필살 답 창을 열었거나 고리가 타는 동안은 하지 않는다 (BotDecision). 값은 [짐작] — 사람 기록(27부터 회복 줄)이 오면 맞춘다.

const LOW := 0.6
const NEAR := 420.0
const DASH_IN := 150.0
## 한 번 찾으러 가면 GO_MAX초까지만, 그 뒤 REST초는 싸운다 (탕약만 쫓다 판이 안 끝나지 않게) [짐작]
const GO_MAX := 4.0
const REST := 8.0

static var _went := 0.0
static var _rest_until := -INF

static var c := {}


static func reset() -> void:
	c = {"go_s": 0.0, "dash": 0}
	_went = 0.0
	_rest_until = -INF


## 순수: pos에서 가장 가까운, limit 안의 자리 (없으면 Vector2.INF).
static func nearest(pos: Vector2, spots: Array, limit: float) -> Vector2:
	var best := Vector2.INF
	var low := limit
	for s: Vector2 in spots:
		if pos.distance_to(s) <= low:
			low = pos.distance_to(s)
			best = s
	return best


static func _field(bot: Object, p: Player) -> Object:
	if &"jars" in bot and bot.get(&"jars") != null:
		return bot.get(&"jars")
	var m := p.get_tree().current_scene if p.is_inside_tree() else null
	return m.get(&"breakables") if m else null


## 이 틱 움직임을 맡았으면 true.
static func tick(bot: Object, p: Player, now: float) -> bool:
	if c.is_empty():
		reset()
	if p.health == null or float(p.health.current) > float(p.health.max) * float(BotHands.P.get("potion_low", LOW)) or now < _rest_until:
		return false
	var f := _field(bot, p)
	if f == null or f.get(&"data") == null:
		return false
	var pos := p.global_position
	var drops: Array = []
	for d: Dictionary in f.get(&"potions"):
		drops.append(d["pos"])
	var to := nearest(pos, drops, NEAR)
	var jar := to == Vector2.INF
	if jar:
		to = nearest(pos, Array(f.get(&"jars")), NEAR)
	if to == Vector2.INF:
		return false
	c["go_s"] += BotDecision.DT
	_went += BotDecision.DT
	if _went >= GO_MAX:
		_went = 0.0
		_rest_until = now + REST
	var dir := (to - pos).normalized()
	p.set_move_input(dir)
	if jar and pos.distance_to(to) <= DASH_IN and not p.is_dashing() and p.dash.can_consume() and BotLift.dash(p, dir):
		c["dash"] += 1
	return true
