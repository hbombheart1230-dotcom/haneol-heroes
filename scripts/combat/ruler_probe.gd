class_name RulerProbe
extends RefCounted
## 재기 가지 전용 (probe/cov-plant) — 절대 합치지 않는다. 봇이 난이도 차이를 가리는지 보려고 게임 값을 환경 변수로 일부러 바꾼다 (12-26, 앞선 probe/bot-ruler-31의 것에 체력·쉬는 틈을 더함).

static var WINDUP := _env("HH_RULER_WINDUP")
static var DMG := _env("HH_RULER_DMG")
static var HP := _env("HH_RULER_HP")
static var REST := _env("HH_RULER_REST")  # 치고 나서 다음 공격까지 (이어 치기 사이는 그대로)
static var CAP := _env("HH_RULER_CAP")  # 한꺼번에 있는 적 최대
static var _nudge := int(_env("HH_RULER_NUDGE", 0.0))  # 거짓 바꿈: 난수만 이만큼 민다
## 실제로 일한 수: 예고, 맞음, 태어난 적, 쉼, 물결 상한을 물은 수.
static var n := {"windup": 0, "dmg": 0, "hp": 0, "rest": 0, "cap": 0}


static func _env(k: String, other := 1.0) -> float:
	return float(OS.get_environment(k)) if OS.get_environment(k) != "" else other


static func windup(w: float) -> float:
	n["windup"] += 1
	return w * WINDUP


static func damage(v: int) -> int:
	n["dmg"] += 1
	return maxi(roundi(v * DMG), 1) if v > 0 else v


static func hp(v: float) -> float:
	n["hp"] += 1
	while _nudge > 0:  # 첫 적이 태어날 때 한 번
		_nudge -= 1
		FightRng.f()
	return v * HP


static func rest(v: float) -> float:
	n["rest"] += 1
	return v * REST


static func cap(v: int) -> int:
	n["cap"] += 1
	return maxi(roundi(v * CAP), 1)
