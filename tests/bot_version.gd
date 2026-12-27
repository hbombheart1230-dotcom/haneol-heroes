class_name BotVersion
extends RefCounted
## 봇 22부터 판 번호로 켜지는 스위치 (12-26). 다른 봇 부품을 부르지 않는다: 부품마다 정적 값을 읽을 때 서로 물고 도는 차례가 생기지 않게.
## 봇 22 = v22<손>: 봇 20 + 화살 비키기(BotArrow) + 여덟 가운데 둘은 무리 먼저(BotTarget mix) + 대장이 둘이면 누구를 칠지 고름(BotTwoBoss).
## 봇 22.1 = v221<손> (12-26): 봇 22에서 본 바닥을 잊지 않는 것 하나만 고침 (BotFloorShown, player_panel.md 31절). 이름에 점을 못 쓴다 (목록이 점으로 나뉜다).
## 한 칸만 바꿔 볼 때는 그 환경 변수를 적는다 (HH_BOT_ARROW=0이면 봇 22에서도 끔).

const AT_22 := {"HH_BOT_ARROW": "1", "HH_BOT_TARGET": "mix", "HH_BOT_TWO": "1"}
const AT_221 := {"HH_BOT_SHOWN": "1"}
## 봇 23 = v23<손> (12-26): 사람이 못 하는 손놀림과 모를 정보를 막은 것. 이기는 수를 맞춘 것이 아니다.
const AT_23 := {"HH_BOT_LIFT": "1", "HH_BOT_TAP": "1", "HH_BOT_REDASH": "1", "HH_BOT_HIDDEN": "1", "HH_BOT_TRACK": "1", "HH_BOT_HEAR": "1",
	"HH_BOT_RESEE": "1", "HH_BOT_WALKHAND": "1", "HH_BOT_FINGER": "1"}
## 봇 24 = v24<손> (12-26): 사람보다 빠르던 손 둘을 잰 값으로 (BotPace).
const AT_24 := {"HH_BOT_FLICKGAP": "1", "HH_BOT_WALKTAP": "1"}
## 봇 25 = v25<손> (12-26): 손 버릇도 사람마다 (BotPeople), 화살·몸의 판정값은 본 것으로 어림 (BotGuess), 헛톡이면 걷는다 (BotTapAir).
const AT_25 := {"HH_BOT_PEOPLE": "1", "HH_BOT_GUESS": "1", "HH_BOT_TAPAIR": "1", "HH_BOT_TAPFLICK": "1"}


## 이 프로세스의 봇이 22판인가 (목록이 있으면 목록이 정한다).
static func is_22() -> bool:
	return _raw().begins_with("v22") or is_23()


## 22.1판인가 (22판의 것도 모두 켜진다).
static func is_221() -> bool:
	return _raw().begins_with("v221") or is_23()


## 23판인가 (22.1판의 것도 모두 켜진다).
static func is_23() -> bool:
	return _raw().begins_with("v23") or is_24()


## 24판인가 (23판의 것도 모두 켜진다).
static func is_24() -> bool:
	return _raw().begins_with("v24") or is_25()


## 25판인가 (24판의 것도 모두 켜진다).
static func is_25() -> bool:
	return _raw().begins_with("v25")


static func _raw() -> String:
	var list := OS.get_environment("HH_BOT_LIST")
	return list if list != "" else OS.get_environment("HH_BOT")


static func ask(key: String) -> String:
	return pick(OS.get_environment(key), key, is_22(), is_221(), is_23(), is_24(), is_25())


## 순수: 적은 값이 먼저, 안 적었으면 그 판의 값.
static func pick(asked: String, key: String, at_22: bool, at_221 := false, at_23 := false, at_24 := false, at_25 := false) -> String:
	if asked != "":
		return asked
	if at_25 and AT_25.has(key):
		return String(AT_25[key])
	if at_24 and AT_24.has(key):
		return String(AT_24[key])
	if at_23 and AT_23.has(key):
		return String(AT_23[key])
	if at_221 and AT_221.has(key):
		return String(AT_221[key])
	return String(AT_22.get(key, "")) if at_22 else ""
