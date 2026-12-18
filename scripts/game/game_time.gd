class_name GameTime
extends RefCounted
## 게임 시간 배율의 기준값. 레벨업 인장 고르기 동안 느리게(예: 0.35) 둔다.
## 히트스톱은 끝나면 1.0이 아니라 이 기준값으로 돌아간다 (느린 시간이 풀리지 않게).

static var base: float = 1.0
## 지금 걸린 멈춤이 끝나는 실제 시각(ms). 겹친 멈춤은 가장 긴 것이 끝날 때까지 이어진다
## (짧은 처치 멈춤이 정예·보스 슬로모션을 일찍 풀지 않게, Codex c6580b8 지적).
static var _stop_until_ms: int = 0
## 묶기 끔 (BigMomentData.keep_merged_stops, Feedback이 판 시작에 둔다).
static var keep_merged := false
static var _tree: SceneTree
## 지금 걸린 멈춤의 배율 (base × 이 값).
static var _stop_scale: float = 1.0
## 긴 멈춤(컷인 느림 등) 안에 걸린 더 짧고 더 센 멈춤(히트스톱). 끝나면 긴 멈춤의 배율로 돌아간다.
static var _inner_until_ms: int = 0
static var _inner_scale: float = 1.0
## 긴 멈춤 끝의 되돌아오는 구간(ms): 이 동안 배율이 _stop_scale에서 1로 부드럽게 올라간다 (하데스 LerpTime).
static var _ramp_ms: int = 0
## 긴 멈춤 처음의 들어가는 구간(ms): 이 동안 배율이 1에서 _stop_scale로 부드럽게 내려간다 (뚝 끊기지 않게, 소개 카드 slow_in).
static var _ease_ms: int = 0
static var _start_ms: int = 0
## 시각(ms) 공급자: 비면 실제 시각. 시뮬레이션은 판 시각을 넣는다 (실제 시각이면 기계 속도에 따라 멈춤 길이가 달라져
## 같은 씨앗이 다른 판이 됐다: 멈춤 중이면 칼 박힘이 안 걸리는 등).
static var clock: Callable
## 멈춤 기록 (점검 도구 tools/shots/stop_audit.gd만 켠다): [시각 ms, 길이 초, 배율, 부른 곳].
static var tracing := false
const TRACE_MAX := 512
static var trace: Array = []
## 멈춤 한 박자로 묶기 (시험판 9 "와장창 끊김 — 연출인지 끊김인지 헷갈림"): 앞 멈춤이 끝나고 merge_gap_ms 안에 오는
## 짧은 멈춤(keep_s 아래)은 건너뛴다 → 붙어 오는 작은 멈춤들이 한 번으로 읽힌다. 0이면 끔 (예전 그대로).
## 값은 CombatFeelData.stop_merge_gap·stop_merge_keep (Feedback이 넣는다).
static var merge_gap_ms: int = 0
## 마지막으로 실제로 건 멈춤이 끝나는 시각 (묶기 판정용, 판 시작은 아주 먼 과거 = 첫 멈춤은 늘 걸린다).
static var _last_end_ms: int = -1000000
static var merge_keep_s: float = 0.2


## 지금 시각(ms): 멈춤·멈춤 간격을 재는 모든 곳이 이것을 쓴다 (BladeBite·SkillHitStop·SkillMultiHit).
static func now_ms() -> int:
	return int(clock.call()) if clock.is_valid() else Time.get_ticks_msec()


## 기준 배율 바꾸기 (인장 고르기 느린 시간). 걸려 있던 멈춤은 지우지 않고 새 기준 위에서 이어 간다
## (정예 처치 슬로모션 직후 인장이 열려도 슬로모션이 사라지지 않게, Codex 5fb5388 지적).
static func set_base(scale: float) -> void:
	base = scale
	_apply()


## 모두 비우기 (시뮬 reset_globals·시험): reset + 묶기 설정·멈춤 기록까지.
## 게임의 판 시작(main._ready)은 reset만 부른다 — Feedback(main의 자식)이 먼저 _ready에서 넣은 묶기 설정을 지우지 않게.
static func reset_all() -> void:
	merge_gap_ms = 0
	keep_merged = false
	merge_keep_s = 0.2
	tracing = false
	trace.clear()
	reset()


## 판 새로 시작·장면 다시 불러오기: 기준 1.0, 걸린 멈춤과 감시도 바로 끊는다 (묶기 설정은 그대로, reset_all 참고).
static func reset() -> void:
	StopBudget.reset()
	_stop_until_ms = 0
	_last_end_ms = -1000000
	_stop_scale = 1.0
	_inner_until_ms = 0
	_ramp_ms = 0
	_ease_ms = 0
	_unwatch()
	set_base(1.0)


static func is_stopped() -> bool:
	return now_ms() < _stop_until_ms


## 히트스톱·슬로모션: duration초(실제 시간) 동안 게임 시간을 base × scale로. tree가 없으면 아무 일도 안 함.
## ramp초(duration 안의 마지막 구간) 동안은 1로 부드럽게 돌아온다. ease_in초(처음 구간) 동안은 1에서 scale로 부드럽게 들어간다.
## 해제는 매 프레임 실제 시각으로 확인한다 (SceneTreeTimer의 ignore_time_scale는 느린 시간에서 일찍 끝났다).
## important: 한 박자 묶기에서도 늘 건다 (반격·넷째 탭 마무리·마무리 처치·기술 컷인·보스 끝 — 이름 붙은 순간).
static func stop(tree: SceneTree, duration: float, scale: float = 0.05, ramp: float = 0.0, important: bool = false,
		ease_in: float = 0.0) -> void:
	if tree == null or duration <= 0.0:
		return
	var merged := merge_gap_ms > 0 and not keep_merged and not important and not is_stopped() and duration < merge_keep_s and now_ms() - _last_end_ms < merge_gap_ms
	if not merged and not important and StopBudgetData.get_default().budget_on():  # 타격 멈춤 예산 (이름 붙은 순간은 빼고)
		duration = StopBudget.allow(now_ms(), duration, _stop_until_ms, StopBudgetData.get_default())
		merged = duration <= 0.0
	if tracing:
		var st := get_stack()
		trace.append([now_ms(), duration, scale, String(st[1]["source"]).get_file() + ":" + str(st[1]["line"]) if st.size() > 1 else "?", merged])
		if trace.size() > TRACE_MAX:
			trace.pop_front()  # 긴 판에서도 최근 것만
	if merged:
		return
	var until := now_ms() + int(duration * 1000.0)
	_last_end_ms = maxi(_last_end_ms, until)
	if is_stopped() and until < _stop_until_ms:
		# 더 긴 멈춤이 이미 걸려 있다. 더 센 멈춤이면 그 안에서 잠깐만 건다 (컷인 중 히트스톱, Codex b11a3b0 지적).
		if scale < _stop_scale and until > _inner_until_ms:
			_inner_until_ms = until
			_inner_scale = scale
			_apply()
		return
	_stop_until_ms = until
	_stop_scale = scale
	_ramp_ms = int(clampf(ramp, 0.0, duration) * 1000.0)
	_ease_ms = int(clampf(ease_in, 0.0, maxf(duration - ramp, 0.0)) * 1000.0)
	_start_ms = now_ms()
	_apply()
	if _tree != tree:
		_unwatch()
		_tree = tree
	if not tree.process_frame.is_connected(_on_frame):
		tree.process_frame.connect(_on_frame)


## 지금 배율을 엔진에 반영 (순수 계산은 current_scale).
static func _apply() -> void:
	Engine.time_scale = base * current_scale(now_ms())


## now 시각의 멈춤 배율: 멈춤이 없으면 1, 안쪽 멈춤이 살아 있으면 둘 중 더 센 쪽.
static func current_scale(at_ms: int) -> float:
	if at_ms >= _stop_until_ms:
		return 1.0
	var outer := _stop_scale
	if _ramp_ms > 0 and at_ms > _stop_until_ms - _ramp_ms:
		outer = lerpf(_stop_scale, 1.0, float(at_ms - (_stop_until_ms - _ramp_ms)) / _ramp_ms)
	elif _ease_ms > 0 and at_ms < _start_ms + _ease_ms:
		outer = lerpf(1.0, _stop_scale, smoothstep(0.0, 1.0, float(at_ms - _start_ms) / _ease_ms))
	return minf(outer, _inner_scale) if at_ms < _inner_until_ms else outer


static func _on_frame() -> void:
	if is_stopped():
		_apply()  # 안쪽 멈춤이 끝나면 긴 멈춤의 배율로
		return
	_stop_scale = 1.0
	_inner_until_ms = 0
	_ramp_ms = 0
	_ease_ms = 0
	Engine.time_scale = base
	_unwatch()


static func _unwatch() -> void:
	if _tree and is_instance_valid(_tree) and _tree.process_frame.is_connected(_on_frame):
		_tree.process_frame.disconnect(_on_frame)
	_tree = null
