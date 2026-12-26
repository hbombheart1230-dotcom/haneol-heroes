class_name SimSkilled
extends RefCounted
## 반격 쓰는 손 (b0c95ea71의 '잘하는 봇'에서 반격만 되살림, 12-22 손 봇): 반격 시간이 열리면 사람처럼 조금 뒤에 반격.
## 원본은 HH_BOT != "plain"이면 기본 켬이었다 — 여기선 기본 꺼짐 (HH_BOT 없는 판 = 예전 봇 그대로, game_autopilot의 _skill_tick이
## 이 파일을 찾아도 on이 거짓이라 아무것도 안 함). 켜는 곳은 BotHands.bind (HH_BOT_COUNTER=1).
## 패 고르기(원본 pick)는 RunBuild가 바뀌어 빼고 첫 장 그대로 (열린 질문).

static var on := false
## [최소, 최대] 창이 열린 뒤 누르기까지 (초, BotRng로 창마다 하나).
static var delay := [0.0, 0.0]
## 창마다 반격을 낼 확률 (BotRng로 창마다 하나, 손 표 counter 칸). 안 내는 창은 그대로 흘려보낸다.
static var prob := 1.0
static var _skip := false
static var _open_at := -1.0
static var _wait := 0.0
static var _serial := 0


static func reset() -> void:
	_open_at = -1.0
	_wait = 0.0
	_serial = 0


## 매 틱: 반격 시간이면 (기다림이 지났으면) 반격. 냈으면 true (그 틱 탭·모으기는 안 함). may = 손가락이 칠 수 있나 (비면 늘).
static func tick(c: SkillCaster, may := Callable()) -> bool:
	if not on or c == null:
		return false
	var open := c.is_counter_open()
	var now := EnemyAttack.now_sec()
	if open and _open_at < 0.0:
		_open_at = now
		_serial += 1
		_wait = BotRng.range_f(&"counter", [_serial], float(delay[0]), float(delay[1]))
		_skip = prob < 1.0 and BotRng.f(&"counter_p", [_serial]) >= prob
	if not open:
		_open_at = -1.0
		return false
	if _skip or not decide(on, open, now - _open_at, _wait):
		return false
	if may.is_valid() and not may.call():
		return false  # 손가락이 아직 못 친다 (BotLift.may_tap): 창이 열려 있으면 다음 틱에 다시
	if BotFinger.active():
		BotFinger.tap(SkillCaster.Slot.COUNTER)
	else:
		BotSwap.real(c.cast.bind(SkillCaster.Slot.COUNTER))
	_open_at = -1.0
	return true


## 순수 판단 (시험용): 켜졌고 창이 열렸고 기다림이 지났으면 반격.
static func decide(enabled: bool, open: bool, open_for: float, wait: float) -> bool:
	return enabled and open and open_for >= wait
