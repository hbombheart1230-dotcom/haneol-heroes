class_name BotPace
extends RefCounted
## 봇 24 (12-26, player_panel.md 34절): 사람보다 빠르던 손을 사람이 잰 만큼으로. 이기는 수나 한 사람의 기록에 맞춘 값이 아니고, 난수를 안 쓴다.
##  HH_BOT_FLICKGAP=1  튕김에서 다음 튕김까지: 사람마다 평균 0.29초, 표준편차 0.08 (김헌 2010, 대한인간공학회지 29(4), 12명, 되도록 빠르게).
##                     앞 봇은 0.15초. 한계: 같은 쪽으로 다섯 번씩 튕긴 값이고 엄지와 검지를 합쳤다.
##  HH_BOT_WALKTAP=1   걷던 손가락으로 톡을 치면 CYCLE 동안 못 걷고 못 튕긴다. 앞 봇은 멈춤 0초.
##                     걷다가 치고 다시 걷는 시간을 바로 잰 연구는 없다. 0.176초는 엄지 글쇠 실험의 회귀식 절편이고 (12명, Silfverberg 2000 그림 5) 빠른 조건이다:
##                     같은 글쇠를 다시 누른 시간의 평균도, 손의 물리적 아래 끝도 아니다 (12-26 아스트라 2차). 못 걷는 시간과 못 튕기는 시간을 같게 둔 것은 편의상 가정이다.
## 그대로 둔 것: 떼고 다시 대는 시간만 따로 잰 값이 없다 (모으기를 뗀 뒤 튕기기 0.15초도 그대로).

const MU := 0.29
const SD := 0.08
const LOAD := -0.5  ## 실력이 좋을수록 빠르다: 다른 손 축(BotPersona.AXES)과 같은 부하 [짐작]
const CYCLE := 0.176
const RELAND := 0.3  ## 0.075 / 0.25 [셈, 잰 값 아님]

static var FLICK: bool = BotVersion.ask("HH_BOT_FLICKGAP") == "1"
static var WALK_TAP: bool = BotVersion.ask("HH_BOT_WALKTAP") == "1"
## HH_BOT_TAPFLICK=1 (v25에만): 멈춤 0.25초 = 뜸 0.075 + 닿음 0.10 + 뜸 0.075인데 봇의 톡은 손을 뗀 때 센다. 튕기려면 마지막 뜸만 남았다.
static var TAP_FLICK: bool = BotVersion.ask("HH_BOT_TAPFLICK") == "1"
static var _gap := -1.0
static var _pause := -1.0


## 튕김 사이 (초). 꺼졌으면 other 그대로.
static func flick_gap(other: float) -> float:
	if not FLICK:
		return other
	if _gap < 0.0:
		_gap = gap_of(BotPersona.index_of(BotHands.NAME))
	return _gap


## 걷다 톡을 치면 못 걷고 못 튕기는 시간 (초): 봇 24는 모두 CYCLE, 봇 25는 사람마다 (BotPeople).
static func cycle() -> float:
	if not BotPeople.ON:
		return CYCLE
	if _pause < 0.0:
		_pause = BotPeople.pause_of(BotPeople.me())
	return _pause


## 봇 25 (12-27, player_panel.md 37절): 걷다 친 톡 뒤, 멈춤의 앞 RELAND만 지나면 튕길 수 있나 (end = 그 톡의 멈춤이 끝나는 때).
static func flick_free(end: float, now: float) -> bool:
	return TAP_FLICK and now >= end - cycle() * (1.0 - RELAND)


## 순수: i번째 사람의 튕김 사이. 끝 사람(20~23)과 가운데 사람은 고유 잡음 0 (BotPersona와 같게), 이름 붙은 손은 평균.
static func gap_of(i: int) -> float:
	var g := BotPersona.factors(i).x if i >= 0 else 0.0
	var e := 0.0
	if BotPersona.drawn(i):
		var r := RandomNumberGenerator.new()
		r.seed = hash(["persona", i, "flick_gap"])
		e = clampf(BotPersona.probit(r.randf()), -2.0, 2.0)
	return clampf(MU + SD * (LOAD * g + sqrt(1.0 - LOAD * LOAD) * e), MU - 2.0 * SD, MU + 2.0 * SD)
