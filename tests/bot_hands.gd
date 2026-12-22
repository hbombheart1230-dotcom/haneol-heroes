class_name BotHands
extends RefCounted
## 손 봇 설정 (HH_BOT, 12-22 docs/design/player_panel.md · astra 검토): HH_BOT이 없으면 꺼짐 = 예전 봇 그대로 (game_autopilot 옛 길).
## 첫 실험은 손 여섯이 아니라 2×2 (걷기 켬/끔 × 반격 켬/끔), 사람 눈 한 가지로:
##   HH_BOT=human, HH_BOT_WALK=0|1, HH_BOT_COUNTER=0|1, HH_BOT_DASHATK=0|1 (기본 0), HH_BOT_PAD=1 (봇 주사위만 더 굴림 — 난수 분리 시험).
## 놓침 주사위·붐빔 놓침·배움은 이 실험에서 끔 (넣지 않음). 반응·영역 끝 짐작·방향 오차만.
## 값은 모두 [짐작] (사람 기록이 오면 바꿈) — 근거 표시는 docs/design/player_panel.md.

static var NAME: String = OS.get_environment("HH_BOT")
static var ON: bool = NAME != "" and NAME != "plain"
static var WALK: bool = OS.get_environment("HH_BOT_WALK") == "1"
static var COUNTER: bool = OS.get_environment("HH_BOT_COUNTER") == "1"
static var DASH_ATK: bool = OS.get_environment("HH_BOT_DASHATK") == "1"
static var PAD: bool = OS.get_environment("HH_BOT_PAD") == "1"
## 4번을 대장에게도 (12-22 고침): 봇 aim을 대장으로 두어 SimCharge의 우두머리 규칙(칼끝 안이면 다 모음)이 돈다. HH_BOT_CHARGE_BOSS=0이면 예전(aim 없음 → 붙어 있으면 안 씀).
static var CHARGE_BOSS: bool = OS.get_environment("HH_BOT_CHARGE_BOSS") != "0"

## 알아챔: 처음 화면에 보인 뒤 이만큼 (지금 SimHuman REACT_MIN/MAX와 같은 범위 [짐작, 선택 반응 시간 연구 범위 안]).
const REACT_MIN := 0.25
const REACT_MAX := 0.45
## 바닥 없는 예고의 영역 끝 짐작 오차 ± (SimHuman.EDGE_ERR와 같음 [짐작]).
const EDGE_ERR := 0.3
## 내닫기 방향 오차 ± 도 (SimHuman.AIM_ERR_DEG와 같음 [짐작]).
const AIM_ERR_DEG := 20.0
## 반격: 창이 열린 뒤 누르기까지 [짐작].
const COUNTER_MIN := 0.20
const COUNTER_MAX := 0.35

static var _bound := 0


## 판마다 한 번 (봇 인스턴스가 바뀌면): 판 상태를 비운다.
static func bind(bot: BossSim) -> bool:
	var id := bot.get_instance_id()
	if id == _bound:
		return false
	_bound = id
	bot.dash_attack = DASH_ATK
	SimSkilled.on = COUNTER
	SimSkilled.delay = [COUNTER_MIN, COUNTER_MAX]
	SimSkilled.reset()
	BotEyes.reset()
	BotMetrics.begin(bot)
	return true


## [bot] 줄의 켠 부분.
static func parts() -> String:
	var a := PackedStringArray(["eyes(on-screen,react %.2f-%.2f,edge±%.1f,aim±%.0f)" % [REACT_MIN, REACT_MAX, EDGE_ERR, AIM_ERR_DEG]])
	a.append("walk" if WALK else "nowalk")
	a.append("counter(%.2f-%.2f)" % [COUNTER_MIN, COUNTER_MAX] if COUNTER else "nocounter")
	if DASH_ATK:
		a.append("dashatk")
	if PAD:
		a.append("pad")
	a.append("charge-boss" if CHARGE_BOSS else "nocharge-boss")
	a.append("miss=off,learn=off,answer=off,flag=%s" % ("on" if SimAnswerWalk.FLAG_ON else "off"))
	return "+".join(a)
