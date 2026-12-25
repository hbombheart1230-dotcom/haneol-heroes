class_name BotSpread
extends RefCounted
## 봇 22-사람 후보 3 (12-26): 한 사람의 반응이 그때그때 흔들리는 폭을 사람 자료에 맞춘다 (HH_BOT_SPREAD=1, 비우면 예전 그대로). 평균은 안 바꾼다.
## 근거: 고르는 반응 1,466명 (Woods 외 2015, Front. Hum. Neurosci. 9:193, 표 2): 평균 0.550초, 사람 사이 표준편차 0.072초 (13%),
##  한 사람 안의 표준편차 0.162초 = 제 평균의 29.5% (일곱 나이대 모두 28~31%). 18~24세 평균 0.472초. 느린 사람일수록 흔들림도 크다.
##  다른 큰 자료 아홉의 사람 사이 폭도 평균의 12~20%.
## 봇 22까지: 여덟 사람 평균 0.31~0.63초 (가운데 0.44, 사람 사이 24%) — 사람 사이는 이미 넓다. 그런데 한 사람 안은 모두 똑같이 0.094초라
##  가장 느린 3번은 제 평균의 15%, 가장 빠른 20번은 30%였다. 고치는 것은 이것 하나: 사람마다 제 평균의 29.5%.
## 빌린 곳의 한계: 마우스로 도형을 고르는 실험이고 이 게임에서 잰 것이 아니다. 모양(고른 폭과 느린 꼬리의 비)은 예전 값 그대로 [짐작].
## 결과가 어느 쪽으로 가든 넣고 빼는 까닭이 아니다. 합격선 (재기 전): ① 평균은 0.005초 안, 흔들림은 제 평균의 27~32% (시험)
##  ② 실력 차례가 안 무너짐: 서툰 21 · 보통 24 · 능숙 20의 피해/분이 여전히 차례대로 ③ 멈춘 판 없음. 이김·피해 변화는 결과로만 적는다.

const CV := 0.295
const LEAST := 0.15  ## 이보다 빨리 알아채지 않는다 (BotPersona.sample과 같은 바닥)

static var ON: bool = OS.get_environment("HH_BOT_SPREAD") == "1"


## 순수: 고른 폭 [낮은 끝, 높은 끝] + 느린 꼬리의 평균과 표준편차.
static func stats(react: Array, tail: float) -> Vector2:
	var wide := float(react[1]) - float(react[0])
	return Vector2((float(react[0]) + float(react[1])) * 0.5 + tail, sqrt(wide * wide / 12.0 + tail * tail))


## 순수: 평균은 그대로, 표준편차를 평균 × CV로. 반환 [낮은 끝, 높은 끝, 꼬리].
static func widen(react: Array, tail: float) -> Array:
	var s := stats(react, tail)
	var k := CV * s.x / maxf(s.y, 0.001)
	var half := (float(react[1]) - float(react[0])) * 0.5 * k
	var mid := s.x - tail * k
	var low := maxf(mid - half, LEAST)
	return [low, 2.0 * mid - low, tail * k]


## 손 값에 넣는다 (느린 꼬리가 있는 봇 12 이후의 사람만).
static func apply(p: Dictionary) -> void:
	if not p.has("react_tail"):
		return
	var w := widen(p["react"], float(p["react_tail"]))
	p["react"] = [w[0], w[1]]
	p["react_tail"] = snappedf(w[2], 0.0001)
