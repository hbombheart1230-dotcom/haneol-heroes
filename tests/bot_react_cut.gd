class_name BotReactCut
extends RefCounted
## 반응 지연만 줄인 봇 (12-27, player_panel.md 37절, 아스트라 3절의 시험): HH_BOT_REACTX=0.5면 본 때부터 알아챌 때까지의 시간이 모두 그 배로 준다.
## 줄이는 것 셋: 화면 반응 react, 느린 꼬리 react_tail, 몸짓 반응 pose_react (바닥이 안 보이는 공격은 이것이 아래 끝이라 함께 줄여야 줄어든다).
## 그대로: 놓침·처음 보는 수·낯설어 헤매는 시간·때 짐작·방향 오차·손놀림(멈춤, 튕김 사이)·걷기·패. 주사위의 열쇠가 예고 번호라 같은 예고는 같은 주사위다.
## 사람다운 새 봇이 아니다: 까닭을 가르는 시험용 갈래다 (반응이 가장 빠른 사람은 절반이면 사람보다 빠르다).

const KEYS: Array[String] = ["react", "react_tail", "pose_react"]

static var X: float = clampf(float(OS.get_environment("HH_BOT_REACTX")), 0.05, 2.0) if OS.get_environment("HH_BOT_REACTX") != "" else 1.0


## 순수: 손 값 p에서 알아채는 시간만 x배로.
static func cut(p: Dictionary, x: float) -> void:
	if x == 1.0:
		return
	for k in KEYS:
		if p.get(k) is Array:
			p[k] = [float(p[k][0]) * x, float(p[k][1]) * x]
		elif p.has(k):
			p[k] = float(p[k]) * x
