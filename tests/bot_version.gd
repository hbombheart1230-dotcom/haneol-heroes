class_name BotVersion
extends RefCounted
## 봇 22부터 판 번호로 켜지는 스위치 (12-26). 다른 봇 부품을 부르지 않는다: 부품마다 정적 값을 읽을 때 서로 물고 도는 차례가 생기지 않게.
## 봇 22 = v22<손>: 봇 20 + 화살 비키기(BotArrow) + 여덟 가운데 둘은 무리 먼저(BotTarget mix) + 대장이 둘이면 누구를 칠지 고름(BotTwoBoss).
## 한 칸만 바꿔 볼 때는 그 환경 변수를 적는다 (HH_BOT_ARROW=0이면 봇 22에서도 끔).

const AT_22 := {"HH_BOT_ARROW": "1", "HH_BOT_TARGET": "mix", "HH_BOT_TWO": "1"}


## 이 프로세스의 봇이 22판인가 (목록이 있으면 목록이 정한다).
static func is_22() -> bool:
	var list := OS.get_environment("HH_BOT_LIST")
	return (list if list != "" else OS.get_environment("HH_BOT")).begins_with("v22")


static func ask(key: String) -> String:
	return pick(OS.get_environment(key), key, is_22())


## 순수: 적은 값이 먼저, 안 적었으면 봇 22의 값.
static func pick(asked: String, key: String, at_22: bool) -> String:
	return asked if asked != "" or not at_22 else String(AT_22.get(key, ""))
