class_name ApCutinClock
extends RefCounted
## 컷인 간격을 판 시계로 (판 시계를 쓰는 시뮬에서는 늘, 12-26): SkillCutin.play는 8초 간격을 실제 시각으로 재고 게임을 0.26초 느리게 한다.
## 빨리 돌리는 자동 조작에서는 기계가 바쁜 만큼 컷인이 나왔다 안 나왔다 해 같은 씨앗이 갈렸다 (컷인이 켜진 기술은 광개토 반격뿐,
## 만주 봇 20 같은 설정 두 번: 24판 중 10판). 게임 코드는 그대로 두고, 틱마다 '지난 컷인 시각'을 판 시계로 셈한 답이 나오게 적어 준다.

const NEVER := -1000000  ## SkillCutin.reset의 값

static var _put := NEVER
static var _at := NEVER


static func tick() -> void:
	if not GameTime.clock.is_valid():  # 폰·보통 실행은 그대로
		return
	SkillCutin._last_ms = next(SkillCutin._last_ms, GameTime.now_ms(), Time.get_ticks_msec(), SkillStageFeel.get_default().cutin_min_gap)


## 순수: 적어 둘 '지난 컷인 시각'. last = 지금 적힌 값 (우리가 적은 값과 다르면 그 사이 컷인이 나왔거나 비워졌다).
static func next(last: int, game_ms: int, wall_ms: int, gap: float) -> int:
	if last != _put:
		_at = NEVER if last == NEVER else game_ms
	if SkillCutin.can_play(game_ms, _at, gap):
		_at = NEVER  # 다음 판의 시계가 처음부터 다시 가도 앞 판 시각이 '앞날'로 남지 않게
		_put = NEVER
	else:
		_put = wall_ms
	return _put
