class_name BotTarget
extends RefCounted
## 봇 22-사람 후보 2 (12-26): 누구에게 가나 (HH_BOT_TARGET=crowd|strong, 없으면 앞 봇처럼 가장 가까운 적). 솜씨와 상관없는 놀이 방식이다.
##  crowd  무리 먼저: 곁에 다른 적이 많은 적에게 간다. 대장전에서도 졸개가 ADDS 넘게 뭉치면 그쪽을 먼저 친다.
##  strong 센 적 먼저: 정예·중장에게 먼저 간다. 없으면 가장 가까운 적.
##  가는 길에 칼이 닿는 적은 두 방식 다 친다 (탭은 가장 가까운 적까지의 거리로 본다).
## 합격선 (12-26, 재기 전): 봇 20과 같은 씨앗 짝에서 ① 다시 정한 것의 20% 넘게 다른 적을 고르고 ② 대장까지 걸린 시간이나 피해/분이 한쪽으로 움직이고 (95% 어림이 0을 안 품음)
##  ③ 안 쓴 씨앗에서도 같은 쪽이고 ④ 멈춘 판이 없다. 이김은 결과로만 적는다. 솜씨를 바꾸는 고침이 아니라 사람 폭을 넓히는 고침이다.
## 만주 보통에서만 합격 (24짝 둘: 대장까지 -7.2초, 안 쓴 씨앗 -9.1초). 명량 어려움·4군 보통은 모름. 이김은 안 달라짐.
##  mix = 여덟 사람 가운데 MIX 둘만 crowd, 나머지는 가장 가까운 적 (메인 12-26): 모두에게 켤 근거가 없다 — 사람은 움직임을 아끼되 다음 몇을 내다본다
##  (Diamond 외 2017, 손으로 목표 열다섯을 거두는 실험). 둘은 실력이 위아래로 하나씩이고, 실력 층의 자로 쓰는 20·21·24와 버릇 끝 22·23은 뺐다.
## 보이는 적만 고르고, LOOK초마다 다시 본다. 값은 모두 [짐작] (사람이 누구를 먼저 치는지 잰 자료를 못 찾음).

const LOOK := 0.8  ## 누구에게 갈지 다시 정하는 사이 (초)
const PACK := 150.0  ## 이 안에 함께 있으면 한 무리 (px)
const WORTH := 120.0  ## 무리의 적 하나를 거리 이만큼(px)과 맞바꾼다
const ADDS := 3  ## 대장전에서 졸개 무리로 치는 수
const MIX := [2, 3]  ## 무리 먼저인 사람 (실력 +0.67 · -1.15) [둘이라는 수도 짐작]

static var ASK: String = BotVersion.ask("HH_BOT_TARGET")
static var STYLE: String = ASK  ## 이 사람의 방식 (mix면 판마다 reset에서 정함)
static var c := {}
static var _now_on: Enemy = null
static var _at := -INF
static var _room_at := -INF


## 셈: picks 다시 정한 수 · far 가장 가까운 적이 아닌 적을 고른 수 · adds 대장 대신 졸개 무리를 고른 수
static func reset() -> void:
	if ASK == "mix":
		STYLE = style_of(BotPersona.index_of(BotHands.NAME)) if not BotPeople.ON else ("crowd" if BotPeople.has(BotPeople.me(), BotPeople.CROWD) else "")
	c = {"style": STYLE, "picks": 0, "far": 0, "adds": 0, "room": {}}
	_room_at = -INF
	_now_on = null
	_at = -INF


## 순수: mix에서 이 사람의 방식 (이름 붙은 손 = -1은 가장 가까운 적).
static func style_of(person: int) -> String:
	return "crowd" if MIX.has(person) else ""


static func on() -> bool:
	return STYLE in ["crowd", "strong"]


## 순수: 고른 자리 번호 (-1 = 없음). tough = 센 적인가.
static func choose(style: String, spots: PackedVector2Array, tough: Array, from: Vector2) -> int:
	var best := -1
	var low := INF
	for i in spots.size():
		var cost := spots[i].distance_to(from)
		if style == "crowd":
			cost -= WORTH * (pack_of(spots, i) - 1)
		elif style == "strong" and not bool(tough[i]):
			cost += 100000.0
		if cost < low:
			low = cost
			best = i
	return best


## 순수: i번째 적의 무리 크기 (자기까지).
static func pack_of(spots: PackedVector2Array, i: int) -> int:
	var n := 0
	for q in spots:
		n += 1 if q.distance_to(spots[i]) <= PACK else 0
	return n


## 이 틱에 갈 적. near = 앞 봇이 고를 적 (대장전이면 대장).
static func pick(bot: StageSim, list: Array, boss: Enemy, near: Enemy, now: float) -> Enemy:
	if c.is_empty():
		reset()
	if not on():
		_count_room(bot, list, boss, now)
	if not on() or (boss and STYLE == "strong"):
		return near
	if now < _at + LOOK and is_instance_valid(_now_on) and _now_on.health and not _now_on.health.is_dead():
		return _now_on
	var v := _look(bot, list, boss)
	var seen: Array[Enemy] = v[0]
	var spots: PackedVector2Array = v[1]
	var tough: Array = v[2]
	var i := choose(STYLE, spots, tough, bot.player.global_position)
	_at = now
	_now_on = near if i < 0 or (boss and pack_of(spots, i) < ADDS) else seen[i]
	c["picks"] += 1 if near != null else 0  # 적이 없는 동안은 틱마다 여기 오므로 세지 않는다
	c["far"] += 1 if _now_on != near else 0
	c["adds"] += 1 if boss and _now_on != boss else 0
	return _now_on


## 보이는 살아 있는 적 (대장은 빼고): [적, 자리, 센 적인가].
static func _look(bot: StageSim, list: Array, boss: Enemy) -> Array:
	var seen: Array[Enemy] = []
	var spots := PackedVector2Array()
	var tough: Array = []
	for e: Enemy in list:
		if e != boss and is_instance_valid(e) and e.health and not e.health.is_dead() and SimHuman.visible(bot, e):
			seen.append(e)
			spots.append(BotSight.at(e))
			tough.append(e.data != null and (e.data.is_elite or e.data.is_boss))
	return [seen, spots, tough]


## 방식이 없을 때 셈만 (판은 그대로): 방식이 있었으면 다른 적을 골랐을 자리가 얼마나 되나. wave·boss 따로.
##  looks LOOK초마다 본 수 · two 둘 넘게 보임 · tough 센 적이 보임 · on_tough 그때 이미 센 적이 가장 가까움 · crowd·strong 다른 적을 골랐을 수 · *_px 더 걸을 거리 합 · pack 셋 넘는 무리가 있음
static func _count_room(bot: StageSim, list: Array, boss: Enemy, now: float) -> void:
	if bot == null or now < _room_at + LOOK:
		return
	_room_at = now
	var v := _look(bot, list, boss)
	var spots: PackedVector2Array = v[1]
	var r: Dictionary = (c["room"] as Dictionary).get_or_add("boss" if boss else "wave", {"looks": 0, "two": 0, "tough": 0, "on_tough": 0, "crowd": 0, "strong": 0, "crowd_px": 0.0, "strong_px": 0.0, "pack": 0})
	r["looks"] += 1
	if spots.is_empty():
		return
	var at := bot.player.global_position
	var i := choose("", spots, v[2], at)
	r["two"] += 1 if spots.size() >= 2 else 0
	r["tough"] += 1 if (v[2] as Array).has(true) else 0
	r["on_tough"] += 1 if v[2][i] else 0
	r["pack"] += 1 if range(spots.size()).any(func(k: int) -> bool: return pack_of(spots, k) >= ADDS) else 0
	for s: String in ["crowd", "strong"]:
		var k := choose(s, spots, v[2], at)
		if k != i:
			r[s] += 1
			r[s + "_px"] += spots[k].distance_to(at) - spots[i].distance_to(at)
