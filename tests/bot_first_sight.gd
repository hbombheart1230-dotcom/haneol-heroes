class_name BotFirstSight
extends RefCounted
## 손 봇 11판 (12-24 메인): 처음 보는 수는 잘 못 읽는다. 대장의 이름 있는 수마다 (필살 범위 모양 · 뽑기 기술 · 광폭 기술 · 디버프 예고 · 평소 기술)
## 그 판에서 처음 만났을 때와 두 번째에 '쪽이나 때를 잘못 짚을' 확률이 더 붙고, 세 번째부터는 그 손의 평소 값이다.
## 잘못 짚은 예고는 그 예고를 놓친 것과 같이 다룬다 (안 피함 — 범위 밖이면 안 맞는다). 필살 범위는 살 곳을 못 읽고 예전처럼 예고에서 멀어지기만 한다.
## 값은 메인이 준 시작값 [짐작 — 사람 기록 없음]. 사용자 12-23 (빌드 25 보통): "쉬워지지 않았어 … 적당해 거의", 소다는 살 곳을 알기 전까지만 어렵다.
## 붙는 수 (메인 12-24): 필살 범위 모양 · 뽑기 기술 · 광폭 새 기술 · 디버프 예고. 대장의 평소 기술과 졸개·정예·중장의 수에는 붙이지 않는다
## (1차 확인에서 평소 기술까지 붙였더니 판당 4~6번 잘못 짚어 시마즈 human 7/12·소다 2/12 — 24 표보다 뚜렷이 낮았다).

## 손 → [처음, 두 번째] 더 붙는 확률. 없는 손은 사람 손 값, 기계·마구 치는 손은 0.
const TABLE := {"human": [0.45, 0.20], "reader": [0.30, 0.10], "good": [0.15, 0.05], "dashsave": [0.15, 0.05], "machine": [0.0, 0.0], "mash": [0.0, 0.0]}
const SHAPE := "필살 범위"

## 처음 온 손 (newcomer): human 값 그대로 + 대장의 평소 기술도 첫 만남에만, 이 몫의 확률로 잘못 짚는다 (1차 확인의 넓은 판을 누그러뜨린 것).
## 사람은 human(대장의 평소 기술을 아는 사람)과 newcomer 사이 — 표에는 둘을 범위로 적는다.
const NEW_HAND := "newcomer"
const ORDINARY_PART := 0.5

static var _met := {}
## 뽑기 기술 셈 (12-24 메인, 기록만): 대장을 처음 본 때부터 첫 뽑기 기술 예고까지 (초, 없으면 -1) · 한 판에 나온 수 · 그 앞에 대장이 건 공격 수.
static var draw := {}
static var _w_serial := -1
static var _w_t0 := -1.0
static var c := {}


static func reset() -> void:
	_met = {}
	c = {"moves": 0, "first": 0, "wrong": 0}
	draw = {"n": 0, "first_s": -1.0, "before": 0, "attacks": 0, "names": {}}
	_w_serial = -1
	_w_t0 = -1.0


## 순수: nth번째 만남(1부터)에 더 붙는 확률.
static func p_of(hand: String, nth: int) -> float:
	var row: Array = BotHands.P["first"] if BotPersona.index_of(hand) >= 0 and BotHands.P.has("first") else TABLE.get(hand, TABLE["human"])
	return float(row[nth - 1]) if nth >= 1 and nth <= row.size() else 0.0


## 이 수를 또 만났다: 이번이 몇 번째인가 (1부터).
static func meet(name: String) -> int:
	if c.is_empty():
		reset()
	var n := int(_met.get(name, 0)) + 1
	_met[name] = n
	if n == 1:
		c["moves"] += 1
	return n


## 이 만남에서 잘못 짚는가 (만남마다 한 번 굴림). serial = 그 만남의 난수 열쇠.
static func wrong(name: String, serial: Array, prior: int = 0) -> bool:
	var nth := meet(name) + prior  # 봇 14: 앞 난이도에서 겪고 온 수 (BotHints.prior)
	var p := p_of(BotHands.NAME, nth)
	if nth <= 2:
		c["first"] += 1
	if p <= 0.0 or BotRng.f(&"first_sight", serial) >= p:
		return false
	c["wrong"] += 1
	return true


## 처음 보면 잘못 짚기 쉬운 수인가: 뽑기 기술 (draw_name) · 디버프를 거는 수 · 광폭 새 기술이 도는 동안의 수. 없는 빌드에서도 읽히게 이름으로 읽는다.
static func named(e: Enemy, d: EnemyAttackData) -> bool:
	if e == null or d == null or e.data == null or not e.data.is_boss:
		return false
	if d.draw_name != "" or (&"debuff" in d and d.get(&"debuff") != null):
		return true
	var run: Object = e.get_meta(&"frenzy_skill_run") as Object if e.has_meta(&"frenzy_skill_run") else null
	return run != null and int(run.get(&"state")) == 2  # BossFrenzySkill.State.RUN


## 순수: 대장의 평소 기술을 nth번째 만났을 때 더 붙는 확률 (처음 온 손의 첫 만남에만).
static func p_ordinary(hand: String, nth: int) -> float:
	if BotPersona.index_of(hand) >= 0:
		return p_of(hand, 1) * float(BotHands.P.get("ordinary", 0.0)) if nth == 1 else 0.0  # 봇 12: 사람마다 0~0.5
	return p_of(hand, 1) * ORDINARY_PART if hand == NEW_HAND and nth == 1 else 0.0


## 대장의 평소 기술 (named가 아닌 것)을 만났다: 처음 온 손만 첫 만남에 잘못 짚을 수 있다.
static func wrong_ordinary(e: Enemy, name: String, serial: Array, prior: int = 0) -> bool:
	if (BotHands.NAME != NEW_HAND and BotPersona.index_of(BotHands.NAME) < 0) or e == null or e.data == null or not e.data.is_boss:
		return false
	var p := p_ordinary(BotHands.NAME, meet(name) + prior)
	if p <= 0.0:
		return false
	c["first"] += 1
	if BotRng.f(&"first_sight", serial) >= p:
		return false
	c["wrong"] += 1
	return true


## 매 틱 (BotDecision, 기록만 — 봇 행동에 안 닿음): 대장의 새 예고를 세고, 뽑기 기술이면 따로 센다.
static func watch(boss: Enemy, now: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss.attack == null:
		return
	if draw.is_empty():
		reset()
	if _w_t0 < 0.0:
		_w_t0 = now
	var a := boss.attack
	if a.state != EnemyAttack.State.WINDUP or a.data == null or a.windup_serial == _w_serial:
		return
	_w_serial = a.windup_serial
	draw["attacks"] += 1
	if a.data.draw_name == "":
		return
	if int(draw["n"]) == 0:
		draw["first_s"] = snappedf(now - _w_t0, 0.1)
		draw["before"] = int(draw["attacks"]) - 1
	draw["n"] += 1
	draw["names"][a.data.draw_name] = int(draw["names"].get(a.data.draw_name, 0)) + 1

