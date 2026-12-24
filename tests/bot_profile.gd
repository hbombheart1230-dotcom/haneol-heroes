class_name BotProfile
extends RefCounted
## 손 여섯의 정의 — 여기 한 곳에만 (12-22 사용자: 기계·사람·잘하는·못하는·내닫기 위주·마구 치는 손을 섞어 본다, 사용자 손은 한 경우일 뿐).
## 값마다 까닭을 적는다. [연구] 공개 연구·일반 지식 범위, [규칙] 게임 규칙·사용자 결정에서 바로 나옴, [짐작] 근거 없음 — 사람 기록(HitRecordLog)이 오면 바꿀 값.
## 이 표를 바꾸면 앞 결과와 견줄 수 없다 → 바꿀 때 docs/design/player_panel.md 16절에 날짜와 까닭을 적는다. 시험 tests/test_bot_profile.gd가 차례(잘하는 ≥ 사람 ≥ 못하는)를 지킨다.
##
## 칸:
##  dodge      예고를 보고 피하는가 (false = 예고를 아예 안 봄)
##  react      [최소, 최대] 처음 화면에 보인 뒤 알아채기까지 (초)
##  miss       예고 하나를 아예 놓칠 확률 (바탕), crowd = 함께 보이는 예고 하나마다 더함 (최대 MISS_CAP)
##  offscreen  화면 밖 예고도 보는가
##  edge_err   바닥 없는 예고의 끝 짐작 오차 ±, aim_err = 내닫기 방향 오차 ± 도
##  walk       걸어서 나갈 수 있으면 걷는가
##  dash_at    "last" 끝 무렵 (예고 0.32초 남을 때) / "notice" 알아채자마자
##  wait_out   피한 뒤 예고가 끝날 때까지 밖에서 기다리는가 (false = 곧장 대장 쪽으로 되돌아감)
##  panic      안 맞을 예고에도 겁먹고 내닫을 확률
##  dash_atk   내닫아 치기: "off" / "full" 가득 찼을 때만 (피할 몫 남김) / "spam" 하나라도 있으면
##  counter    반격 창이 열렸을 때 반격을 낼 확률, counter_delay = [최소, 최대] 창이 열린 뒤 누르기까지.
##             [규칙] 게임은 창이 열린 동안의 탭을 반격으로 바꾼다 → 피하고 계속 두드리는 손은 모두 반격이 나간다. 그래서 피하는 손은 모두 1.0이고
##             손 차이는 늦음(counter_delay)뿐이다 (astra 3차: 확률을 낮추면 '반격 포기 + 그동안 탭도 멈춤'이 되어 두 가지가 섞였다).
##  charge     4번(기 모으기)을 쓰는가 (SimCharge — 안전할 때 모음)
##  answer     필살 답·군기 꺾기: "always" / "after_fail" 그 판에서 필살에 한 번 당한 뒤부터 / "rare" 창마다 ANSWER_RARE 확률 / "never"
##  cards      패 고르기 (BotCardPick): "first" / "random" / "damage"

const MISS_CAP := 0.8
## answer = "rare"일 때 창마다 답을 알아볼 확률 [짐작: 못하는 손은 다섯 번에 한 번쯤 안내 글을 읽는다].
const ANSWER_RARE := 0.2
## 답 창이 열린 뒤 답 물체로 움직이기까지 (초) = 그 손의 react 최대 + 이 값 [짐작: 안내 글·표식을 읽는 시간].
const ANSWER_READ := 0.3
## 안내 글을 읽는 손 (reader, 메인 12-23): 글이 READ_SEC 떠 있으면 READ_P 확률로 알아듣는다 [짐작 0.7 — 사람 자료 없음, HH_BOT_READ_P로 범위를 본다].
const READ_SEC := 1.0
const READ_P := 0.7


static func read_p() -> float:
	var v := OS.get_environment("HH_BOT_READ_P")
	if v == "" and BotHands.P.has("read_p"):
		return float(BotHands.P["read_p"])  # 봇 12: 사람마다
	return clampf(float(v), 0.0, 1.0) if v != "" else READ_P

const HANDS := {
	# 마구 치는 손 — 바닥. 예고도 무대 장치·장판도 안 보고 (astra 3차) 대장에 붙어 탭만 한다 (4번 모으기 없음). [규칙] 사용자 12-22 '뚜까패는 손': 답은 절대 일부러 안 함.
	# 반격은 스스로 내닫지 않으니 거의 안 열린다 (열리면 탭이 반격으로 바뀜 — 게임 규칙 그대로 둠). 패는 읽지 않고 첫 장 [짐작].
	"mash": {"dodge": false, "react": [0.0, 0.0], "miss": 1.0, "crowd": 0.0, "offscreen": false, "edge_err": 0.0, "aim_err": 0.0,
		"walk": false, "dash_at": "last", "wait_out": false, "panic": 0.0, "dash_atk": "off",
		"counter": 0.0, "counter_delay": [0.0, 0.0], "charge": false, "answer": "never", "cards": "first"},
	# 못하는 손. react [연구: 선택 반응 0.35~0.5초 + 터치 지연, 서툰 끝] · miss 0.20·crowd 0.12 [짐작] · 방향 오차 35도 [짐작].
	# 걷지 않고 알아채자마자 내닫는다, 피한 뒤 곧장 되돌아간다, 겁먹은 내닫기 30%, 내닫아 치기 마구 → 피할 내닫기가 모자람 [모두 짐작 — '못함'의 내용].
	# 반격은 늦게 0.30~0.60초 [짐작]. 답은 드물게 [규칙: 사용자 12-22].
	"sloppy": {"dodge": true, "react": [0.40, 0.60], "miss": 0.20, "crowd": 0.12, "offscreen": false, "edge_err": 0.3, "aim_err": 35.0,
		"walk": false, "dash_at": "notice", "wait_out": false, "panic": 0.30, "dash_atk": "spam",
		"counter": 1.0, "counter_delay": [0.30, 0.60], "charge": true, "answer": "rare", "cards": "random"},
	# 사람 손. react 0.25~0.45 [연구 범위 안, 값은 짐작 — SimHuman과 같음] · miss 0.05·crowd 0.08 [짐작, SimHuman CROWD] · 오차 SimHuman 그대로.
	# 걸을 수 있으면 걷고 아니면 끝 무렵 내닫기 [규칙: 사용자 12-22 '걸어서 피할 수 있는 건 걷는다'], 내닫아 치기는 가득 찼을 때만 [짐작].
	# 반격 0.20~0.35초 뒤 [짐작]. 답은 그 판에서 필살에 한 번 당한 뒤부터 [규칙: 메인 12-22]. 패는 무작위 [짐작: 사람 고르기 기록 없음 — 12절].
	"human": {"dodge": true, "react": [0.25, 0.45], "miss": 0.05, "crowd": 0.08, "offscreen": false, "edge_err": 0.3, "aim_err": 20.0,
		"walk": true, "dash_at": "last", "wait_out": true, "panic": 0.0, "dash_atk": "full",
		"counter": 1.0, "counter_delay": [0.20, 0.35], "charge": true, "answer": "after_fail", "cards": "random"},
	# 잘하는 손. react 0.20~0.30 [연구: 단순 반응 ~0.2초] · miss 0.02·crowd 0.04·오차 10도 [짐작].
	# 걷기 먼저 + 끝 무렵 내닫기, 반격 0.12~0.22초 뒤 [짐작], 답은 늘 [규칙: 메인 12-22]. 패는 '피해 먼저' [짐작 — 12절 시범에서 첫 장보다 낫지 않았음, 그대로 둠].
	# 안내 글을 읽는 손 = 사람 손과 모두 같고 답 칸만 다르다 [규칙: 메인 12-23]: 안내 글이 뜬 창은 READ_P 확률로 읽고 안다 (못 읽으면 사람 손처럼 당한 뒤).
	"reader": {"dodge": true, "react": [0.25, 0.45], "miss": 0.05, "crowd": 0.08, "offscreen": false, "edge_err": 0.3, "aim_err": 20.0,
		"walk": true, "dash_at": "last", "wait_out": true, "panic": 0.0, "dash_atk": "full",
		"counter": 1.0, "counter_delay": [0.20, 0.35], "charge": true, "answer": "read", "cards": "random"},
	"good": {"dodge": true, "react": [0.20, 0.30], "miss": 0.02, "crowd": 0.04, "offscreen": false, "edge_err": 0.15, "aim_err": 10.0,
		"walk": true, "dash_at": "last", "wait_out": true, "panic": 0.0, "dash_atk": "full",
		"counter": 1.0, "counter_delay": [0.12, 0.22], "charge": true, "answer": "always", "cards": "damage"},
	# 기계 손 — 천장. 바로 알아채고 (0.05초 = 한 판단 틱 남짓 [규칙: 0이면 예고 첫 틱의 겨눔이 안 정해진 것을 읽음]) 놓침·오차 없음, 화면 밖도 봄.
	# 걷기 + 끝 무렵 내닫기 + 반격 0.05초 + 답 늘 + 내닫아 치기는 good과 같게 (astra 3차: 없으면 천장이 아님). '사람이 아니어도 깰 수 있나'만 본다.
	# 천장이라고 보장되지는 않는다 — 끝 무렵까지 기다리는 버릇·걷기로 반격 기회를 잃는 것은 good과 같다.
	"machine": {"dodge": true, "react": [0.05, 0.05], "miss": 0.0, "crowd": 0.0, "offscreen": true, "edge_err": 0.0, "aim_err": 0.0,
		"walk": true, "dash_at": "last", "wait_out": true, "panic": 0.0, "dash_atk": "full",
		"counter": 1.0, "counter_delay": [0.05, 0.05], "charge": true, "answer": "always", "cards": "damage"},
	# 내닫기 위주 손 = 사람 손과 눈·반응·놓침이 같고 버릇만 다르다 [규칙: 사용자 12-08 '내닫기 먼저 하고 친다'].
	# 걷지 않고 알아채자마자 내닫는다, 피한 뒤엔 밖에서 기다린다, 내닫아 치기 마구. 나머지는 사람 손과 같음.
	"dashfirst": {"dodge": true, "react": [0.25, 0.45], "miss": 0.05, "crowd": 0.08, "offscreen": false, "edge_err": 0.3, "aim_err": 20.0,
		"walk": false, "dash_at": "notice", "wait_out": true, "panic": 0.0, "dash_atk": "spam",
		"counter": 1.0, "counter_delay": [0.20, 0.35], "charge": true, "answer": "after_fail", "cards": "random"},
}

## 내닫기를 아끼는 손 (dashsave, 메인 12-23) = dashfirst와 모두 같고 내닫아 치기만 '가득 찼을 때만' — 피할 내닫기를 남긴다.
## '숙련자'가 아니다: dashfirst(헤픈 끝)와 나란히 두어 대장이 내닫기 낭비를 얼마나 벌하는지 본다 (player_panel.md 21절).
static func _dashsave() -> Dictionary:
	var d: Dictionary = (HANDS["dashfirst"] as Dictionary).duplicate(true)
	d["dash_atk"] = "full"
	return d


## 실력 차례 (상식 시험 1: 끝 체력이 이 차례로 내려가야 한다). machine은 good 위, dashfirst는 human과 같은 실력대 (버릇만 다름).
const SKILL_ORDER := ["good", "human", "sloppy", "mash"]


## 이름 → 칸 (모르는 이름은 human). 돌려준 사전은 고쳐도 표에 닿지 않는다.
static func of(hand: String) -> Dictionary:
	if hand == "dashsave":
		return _dashsave()
	# newcomer (봇 11, 메인 12-24) = human과 손은 같고, 대장의 평소 기술도 처음 만났을 때 잘못 짚는다 (BotFirstSight). 사람은 human과 newcomer 사이.
	if BotPersona.index_of(hand) >= 0:
		return BotPersona.sample(BotPersona.index_of(hand))  # 봇 12: 집단의 한 사람
	return (HANDS.get(hand, HANDS["human"]) as Dictionary).duplicate(true)


static func has(hand: String) -> bool:
	return HANDS.has(hand) or hand == "dashsave" or hand == "newcomer" or BotPersona.index_of(hand) >= 0
