class_name StopBudget
extends RefCounted
## 보통 멈춤의 초당 예산 (StopBudgetData, 순수 계산 + 기록). GameTime.stop이 important가 아닌 멈춤에 부른다.
## 멈춤이 '새로 더하는' 느린 시간만 센다: 이미 걸린 멈춤 안쪽은 0, 걸린 멈춤을 늘리면 늘어난 만큼.

## 허락한 새 느린 시간 기록: [시작 ms, 초].
static var _log: Array = []


## 멈춤 duration초를 now_ms에 걸려 할 때 허락할 길이(초). 0이면 걸지 않는다.
## busy_until_ms: 지금 걸린 멈춤이 끝나는 시각 (없으면 now 이하).
static func allow(now_ms: int, duration: float, busy_until_ms: int, d: StopBudgetData) -> float:
	var start := maxi(now_ms, busy_until_ms)
	var extra := float(now_ms + int(duration * 1000.0) - start) / 1000.0
	if extra <= 0.0:
		return duration  # 걸린 멈춤 안쪽: 느린 시간을 더하지 않음
	var left := d.budget_s - used(now_ms, d.window_s)
	if left < d.min_slice_s:
		return 0.0
	var take := minf(extra, left)
	_log.append([now_ms, take])
	return float(start - now_ms) / 1000.0 + take


## 지난 window초 안에 허락한 새 느린 시간 합 (오래된 기록은 버린다).
static func used(now_ms: int, window: float) -> float:
	var from := now_ms - int(window * 1000.0)
	while not _log.is_empty() and int(_log[0][0]) < from:
		_log.pop_front()
	var s := 0.0
	for e in _log:
		s += float(e[1])
	return s


static func reset() -> void:
	_log.clear()
