class_name StopBudgetData
extends Resource
## 타격 멈춤 줄이기 (12-18 '떼로 죽일 때 끊김': 무리 속에서 게임이 33~41% 시간 느려져 있었다, PC 봇 조사).
## 이름 붙은 큰 순간(GameTime.stop의 important: 4타 마무리·반격·컷인·마무리 처치·우두머리 등)은 늘 그대로.
## 시험 스위치 '타격 멈춤': 0 지금 · 1 예산 · 2 예산 + 졸개 처치 멈춤 끔.
const PATH := "res://data/feel/stop_budget.tres"

## 0 지금 그대로 · 1 예산 · 2 예산 + 졸개 처치 멈춤(feedback_kill) 끔.
@export_range(0, 2) var mode: int = 0
## 예산: 지난 window_s초 동안 보통 멈춤이 새로 더한 느린 시간이 이만큼(초)을 넘지 않게.
@export var budget_s: float = 0.25
@export var window_s: float = 1.0
## 남은 예산이 이보다 짧으면 멈춤을 걸지 않는다 (한 프레임짜리 떨림 없이).
@export var min_slice_s: float = 0.02

static var _cached: StopBudgetData


static func get_default() -> StopBudgetData:
	if _cached == null:
		_cached = load(PATH) as StopBudgetData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = StopBudgetData.new()
	return _cached


func budget_on() -> bool:
	return mode >= 1


func kill_freeze_on() -> bool:
	return mode < 2
