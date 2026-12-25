class_name BotFloorShown
extends RefCounted
## 봇 22.1 (12-26, player_panel.md 31절): 늦게 뜬 바닥(어려움, TellShowData LATE)은 뜬 순간부터 잰다.
## 앞 봇은 '바닥이 뜬 지'를 남은 예고로 거꾸로 셌다 (late_window − windup_left). 고리가 다 찬 뒤 더 쥐면(late_hold) 남은 예고가 0에서 쥔 몫으로 되돌아가
## 막 본 바닥을 잊었고, 예고 시계가 느려지면(CommanderTurn.stagger, 얼림) 바닥을 오래 보고도 못 본 것으로 셌다.
## 바닥이 다시 숨으면(남은 예고가 late_window 위로 늘어남: 필살의 가짜 다리) 새로 뜰 때부터 다시 잰다. 예고가 바뀌어도(windup_serial) 새로.
## 바닥이 처음부터 보이는 보통과 끝까지 안 보이는 지옥은 여기서 아무것도 안 바뀐다. 난수를 안 쓴다.

const EPS := 0.001  ## 되감기가 없는 예고에서 앞 봇보다 한 틱 이르지 않게 (소수 오차)

static var ON: bool = BotVersion.ask("HH_BOT_SHOWN") == "1"
static var held := 0  ## 이 고침으로 바닥을 안 예고 수 ([bot] 줄 shown)


## 매 틱, 보이는 예고마다 (BotEyes.update): 바닥이 뜬 때를 적는다.
static func tick(inf: Dictionary, a: EnemyAttack, now: float) -> void:
	if not ON:
		return
	var ts := TellShowData.get_default()
	if ts.mode_for(a.tell_level) != TellShowData.Mode.LATE or a.windup_left() > ts.late_window:
		inf.erase("shown")
	elif not inf.has("shown") or int(inf["shown"][0]) != a.windup_serial:
		inf["shown"] = [a.windup_serial, now]


## 뜬 지 이 손의 반응만큼 지났나.
static func known(inf: Dictionary, a: EnemyAttack, now: float) -> bool:
	if not ON or not inf.has("shown") or int(inf["shown"][0]) != a.windup_serial or now - float(inf["shown"][1]) - EPS < float(inf["delay"]):
		return false
	if int(inf.get("shown_told", -1)) != a.windup_serial:
		inf["shown_told"] = a.windup_serial
		held += 1
	return true
