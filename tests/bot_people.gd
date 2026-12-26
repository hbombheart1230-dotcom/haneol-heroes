class_name BotPeople
extends RefCounted
## 봇 25 (12-26, player_panel.md 35절): 스물네 사람. 손 버릇도 사람마다 다르다. 하나를 고르거나 한 사람에게 맞춘 것이 아니다.
## 실력 인자 g의 차례로 여덟씩 서툰·보통·능숙. 무리마다 버릇이 똑같이 섞여, 실력의 몫과 버릇의 몫을 따로 볼 수 있다:
##  멈춤 (걷다 톡을 칠 때 못 걷고 못 튕기는 시간) 여덟 자리가 짧은 데서 긴 데까지 고르게 · 제 손을 아는 사람 넷 · 무리 먼저 둘 · 소리 끈 사람 둘 (뒤의 둘은 봇 22의 여덟과 같은 몫).
## 여기 값은 모두 [짐작]이다: 걷다 톡의 멈춤을 바로 잰 연구도, 사람들이 얼마나 다른지도 못 찾았다. 난수를 안 쓴다.
## HH_BOT_PEOPLE=1 (v25면 켜짐). 끝 사람 넷(20~23)·가운데(24)·이름 붙은 손은 멈춤 MU, 제 손을 모르고, 앞 봇의 취향 그대로 (표에는 안 넣는다).

const ALL: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 25, 26, 27, 28]
const GROUP := 8
const NAMES: Array[String] = ["서툰", "보통", "능숙"]
const MU := 0.25  ## 뜸 0.075 + 닿음 0.10 + 뜸 0.075 (셈)
const SD := 0.07  ## 튕김 사이에서 잰 비 0.08/0.29를 빌림
const ENDS := Vector2(0.13, 0.39)
## 멈춤 차례(0 짧음 ~ 7 긺)에서 고른 자리들: 합이 같아 짧은 쪽과 긴 쪽에 고르게 놓인다.
const KNOWS := [0, 3, 5, 6]
const CROWD := [1, 6]
const DEAF := [2, 5]

static var ON: bool = BotVersion.ask("HH_BOT_PEOPLE") == "1"
static var _seats := {}  # 사람 → [무리, 멈춤 차례]


## 순수: 이 사람의 [무리 0~2, 멈춤 차례 0~7]. 스물넷 밖이면 [].
static func seat_of(i: int) -> Array:
	if _seats.is_empty():
		var by_skill: Array = ALL.duplicate()
		by_skill.sort_custom(func(a: int, b: int) -> bool: return BotPersona.factors(a).x < BotPersona.factors(b).x)
		@warning_ignore("integer_division")
		for g in ALL.size() / GROUP:
			var row: Array = by_skill.slice(g * GROUP, (g + 1) * GROUP)
			row.sort_custom(func(a: int, b: int) -> bool: return hash(["people", a]) < hash(["people", b]))
			for k in GROUP:
				_seats[row[k]] = [g, k]
	return _seats.get(i, [])


## 순수: 이 사람의 멈춤 (초).
static func pause_of(i: int) -> float:
	var s := seat_of(i)
	return MU if s.is_empty() else clampf(MU + SD * BotPersona.probit((int(s[1]) + 0.5) / GROUP), ENDS.x, ENDS.y)


static func has(i: int, seats: Array) -> bool:
	var s := seat_of(i)
	return not s.is_empty() and seats.has(s[1])


static func me() -> int:
	return BotPersona.index_of(BotHands.NAME)


## 순수: 이 사람이 가져야 할 손.
static func want(i: int) -> Dictionary:
	var s := seat_of(i)
	return {"who": i, "group": s[0] if not s.is_empty() else -1, "pause": snappedf(pause_of(i), 0.001), "gap": snappedf(BotPace.gap_of(i), 0.001),
		"knows": has(i, KNOWS), "crowd": has(i, CROWD), "deaf": has(i, DEAF)}


## [bot] 줄: 이 판에 실제로 걸린 손 (자리 표가 아니라 봇이 쓰는 값). ok = 자리 표와 같다. 다르면 pair_run이 그 판을 오류로 센다.
static func report() -> Dictionary:
	var i := me()
	var d := {"who": i, "group": want(i)["group"], "pause": snappedf(BotPace.cycle(), 0.001) if BotPace.WALK_TAP else 0.0, "gap": snappedf(BotPace.flick_gap(0.0), 0.001),
		"knows": BotTapSense.on(), "crowd": BotTarget.STYLE == "crowd", "deaf": float(BotHands.P.get("ear", 1.0)) == 0.0}
	d["ok"] = not seat_of(i).is_empty() and d == want(i)
	return d
