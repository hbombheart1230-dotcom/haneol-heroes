class_name BotTapAir
extends RefCounted
## 봇 25 (12-26 관문이 찾음, player_panel.md 35절, HH_BOT_TAPAIR=1, v25면 켜짐): 헛톡이면 걷는다.
## 멈춤이 톡 사이보다 긴 사람은 톡마다 멈춤이 다시 늦춰져 영영 못 걸었다 (4군-세종 보통 씨앗 46: 589초를 서서 화면 밖 적에게 톡 2,107번).
## 이기는 수나 기록에 맞추려는 값이 아니다. 사람이면 안 할 행동을 막는 고침이다.
##  LOOK초 동안 잇달아 쳤는데 맞는 적이 안 보이고, 걷고 싶으면: LOOK초만큼 걷고 나서 다시 쳐 본다. 그 사이 맞는 적이 보이면 곧 다시 친다.
##  맞는 적이 보이면 앞처럼 서서 이어 친다.
## 새 숫자는 없다: LOOK = 누구에게 갈지 다시 보는 사이 (BotTarget.LOOK). 보는 것은 화면 안 적의 체력이 줄거나 쓰러진 것뿐이다. 난수를 안 쓴다.

const DT := 1.0 / 60.0

static var ON: bool = BotVersion.ask("HH_BOT_TAPAIR") == "1"
## walks 헛톡이라 걷기로 바꾼 번, walk_t 그렇게 걸은 틱
static var c := {"walks": 0, "walk_t": 0}
static var _hp := {}  # 보이던 적 번호 → 체력
static var _from := -INF  # 맞는 적 없이 치기 시작한 때
static var _last := -INF  # 마지막 톡
static var _left := 0.0  # 더 걸을 시간


static func reset() -> void:
	c = {"walks": 0, "walk_t": 0}
	_hp = {}
	_from = -INF
	_last = -INF
	_left = 0.0


## 매 틱: 화면 안에서 맞은 적이 있나.
static func watch(bot: StageSim, list: Array) -> void:
	if not ON:
		return
	var here := {}
	var next := {}
	for e: Enemy in list:
		here[e.get_instance_id()] = true
		if e.health != null and SimHuman.visible(bot, e):
			next[e.get_instance_id()] = e.health.current
	if struck(_hp, next, here):
		_from = -INF
		_left = 0.0
	_hp = next


## 순수: 앞 틱에 보이던 적의 체력이 줄었거나 (now) 쓰러져 없어졌나 (here = 아직 있는 적).
static func struck(was: Dictionary, now: Dictionary, here: Dictionary) -> bool:
	for id: int in was:
		if not here.has(id) or (now.has(id) and int(now[id]) < int(was[id])):
			return true
	return false


## 톡을 쳤다.
static func tapped(now: float) -> void:
	if _from == -INF or now - _last > BotTarget.LOOK:
		_from = now
	_last = now


## 치려 한다: true면 치지 않고 걷는다.
static func walk_first(wants: bool, now: float) -> bool:
	if not ON or not wants:
		_left = 0.0
		return false
	if _left > 0.0:
		return true
	if _from == -INF or now - _last > BotTarget.LOOK or now - _from < BotTarget.LOOK:
		return false
	_left = BotTarget.LOOK
	_from = -INF
	c["walks"] += 1
	return true


## 틱의 맨 뒤: 진짜로 걸은 만큼만 센다 (손이 떠 있는 동안은 아직 못 걷는다).
static func tick(walked: bool) -> void:
	if walked and _left > 0.0:
		_left -= DT
		c["walk_t"] += 1
