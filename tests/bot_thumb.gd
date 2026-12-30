class_name BotThumb
extends RefCounted
## 봇 12 (설계 검토 F1·F2): 엄지와 시간 감각.
##  - 남은 시간을 틀리게 본다: 예고마다 본 값 = 진짜 × (1 + tw × z) (z는 그 예고에 하나).
##  - 내닫는 때가 흔들린다: 끝 무렵 문턱 = 0.32초 + tjit × z2.
##  - 튕기기가 안 먹힌다: 시도마다 flick_fail 확률로 그 틱은 내닫지 못하고 RETRY 뒤에 다시 한다.
## 봇 12 칸이 없는 손은 모두 0 = 예전 그대로. 아직 없음: 끌기→튕기기 전환 지연, 끌며 못 침, 엄지가 가리는 자리, 내닫아 치기의 실패.

const RETRY := 0.15
static var c := {"flick": 0, "fumble": 0}


static func reset() -> void:
	c = {"flick": 0, "fumble": 0}


## 순수: 본 남은 시간.
static func seen_left(left: float, w: float, z: float) -> float:
	return maxf(left * (1.0 + w * z), 0.0)


static func left_of(inf: Dictionary, left: float) -> float:
	var w := float(BotHands.P.get("tw", 0.0))
	return left if w <= 0.0 else seen_left(left, w, BotRng.n(&"tsense", inf["serial"]))


## 끝 무렵 문턱 (초).
static func dash_line(inf: Dictionary) -> float:
	var j := float(BotHands.P.get("tjit", 0.0))
	return BossSim.REACT if j <= 0.0 else maxf(BossSim.REACT + j * BotRng.n(&"tjit", inf["serial"]), 0.05)


## 걸어서 될지 짐작할 때의 걸음 빠르기 곱 (예고마다 하나).
static func walk_guess(inf: Dictionary) -> float:
	var e := float(BotHands.P.get("walk_err", 0.0))
	return 1.0 if e <= 0.0 else 1.0 + BotRng.range_f(&"wguess", inf["serial"], -e, e)


## 이 예고를 걸어서 피해 볼 사람인가 (walk_p가 없으면 손 표의 walk 그대로).
static func walks(inf: Dictionary) -> bool:
	if not BotHands.P.has("walk_p"):
		return BotHands.b("walk")
	return BotRng.f(&"walkp", inf["serial"]) < float(BotHands.P["walk_p"])


## 순수: 이번 시도가 실패인가.
static func fails(p: float, roll: float) -> bool:
	return p > 0.0 and roll < p


## 튕기려 한다: true면 이 틱은 못 내닫는다 (실패했거나 다시 하기를 기다리는 중).
static func fumble(inf: Dictionary, now: float) -> bool:
	var p := float(BotHands.P.get("flick_fail", 0.0))
	if p <= 0.0:
		return false
	if now < float(inf.get("flick_at", -1.0)):
		return true
	var k := int(inf.get("flick_k", 0))
	inf["flick_k"] = k + 1
	c["flick"] += 1
	if not fails(p, BotRng.f(&"flick", (inf["serial"] as Array) + [k])):
		return false
	inf["flick_at"] = now + BotPace.flick_gap(RETRY)
	c["fumble"] += 1
	return true
