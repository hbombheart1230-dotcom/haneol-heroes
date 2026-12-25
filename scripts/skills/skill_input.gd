class_name SkillInput
extends RefCounted
## 스킬 입력의 누름 상태 (순수 로직, 터치 ID 기준).
## 짧게 눌렀다 떼기 = 탭, hold_threshold 이상 누르기 = 충전, 떼면 충전 발동.
## 입력원은 스킬 버튼(BUTTON) 또는 이동 손가락의 제스처(GESTURE).

enum State { IDLE, PRESSED, CHARGING, CONSUMED }
enum Source { BUTTON, GESTURE }

## 이 시간(초) 이상 누르면 충전으로 본다 (press에서 입력원별로 바꿀 수 있음).
var hold_threshold: float = 0.2
## 충전 시작 후 최대 충전까지 시간(초).
var full_charge_time: float = 1.0
## 첫 마디를 당겨 채우기: 모으기 시작 뒤 first_stage_time초부터 충전량이 first_stage_ratio보다 작지 않다 (0이면 끔, ChargeScaling).
var first_stage_time: float = 0.0
var first_stage_ratio: float = 0.0

var state: State = State.IDLE
var source: Source = Source.BUTTON
var index: int = -1
var _press_time: float = 0.0
var _threshold: float = 0.2
## 이번 누름의 원래 시작 시간 (미루기 전).
var _first_threshold: float = 0.2


func is_down() -> bool:
	return state != State.IDLE


func is_from(p_source: Source) -> bool:
	return is_down() and source == p_source


## threshold < 0이면 hold_threshold를 쓴다.
func press(p_index: int, time: float, p_source: Source = Source.BUTTON, threshold: float = -1.0) -> bool:
	if state != State.IDLE:
		return false
	index = p_index
	source = p_source
	state = State.PRESSED
	_press_time = time
	_threshold = hold_threshold if threshold < 0.0 else threshold
	_first_threshold = _threshold
	return true


## 누름을 다른 기술(예: 파도격)이 즉시 사용했을 때. 손을 뗄 때 아무 것도 발동하지 않는다.
func consume() -> void:
	if state != State.IDLE:
		state = State.CONSUMED


## 아직 판정 중이면 모으기 시작을 빨라야 at으로 미룬다 (손가락이 움직이는 동안은 모으기가 아니다). 누른 시각은 그대로.
## 미룸은 원래 시작 시간 + most초까지만: 계속 떠는 손가락도 끝내 모으기가 된다.
func start_no_sooner(at: float, most: float) -> void:
	if state == State.PRESSED:
		_threshold = maxf(_threshold, minf(at - _press_time, _first_threshold + most))


## 반환: 이번 호출에서 충전 상태로 들어갔으면 true.
func update(time: float) -> bool:
	if state == State.PRESSED and time - _press_time >= _threshold:
		state = State.CHARGING
		return true
	return false


## 이번 누름의 모으기 시작 시간(초).
func threshold() -> float:
	return _threshold


## 누른 뒤 지난 시간(초, 누르지 않았으면 0).
func held(time: float) -> float:
	return time - _press_time if state != State.IDLE else 0.0


## 모으기 시작 전(PRESSED) from초 뒤부터 시작 시간까지 0~1 (모으기 고리가 옅게 차오름). 아니면 0.
func pending_ratio(time: float, from: float) -> float:
	if state != State.PRESSED:
		return 0.0
	return clampf((time - _press_time - from) / maxf(_threshold - from, 0.001), 0.0, 1.0)


## 0~1 충전량 (충전 중이 아니면 0).
func charge_ratio(time: float) -> float:
	if state != State.CHARGING:
		return 0.0
	var t := charged_time(time)
	var k := clampf(t / maxf(full_charge_time, 0.001), 0.0, 1.0)
	if first_stage_time > 0.0 and t >= first_stage_time - 0.000001:  # 시각 뺄셈의 끝자리 오차
		k = maxf(k, first_stage_ratio)
	return k


## 모으기 시작 뒤 지난 시간(초, 충전 중이 아니면 0).
func charged_time(time: float) -> float:
	return time - _press_time - _threshold if state == State.CHARGING else 0.0


## 반환: {"kind": "tap" | "charge" | "none", "charge": float}
func release(p_index: int, time: float) -> Dictionary:
	if p_index != index or state == State.IDLE:
		return {"kind": "none", "charge": 0.0}
	update(time)
	var out := {"kind": "none", "charge": 0.0}
	match state:
		State.PRESSED:
			out = {"kind": "tap", "charge": 0.0}
		State.CHARGING:
			out = {"kind": "charge", "charge": charge_ratio(time)}
	reset()
	return out


func reset() -> void:
	state = State.IDLE
	index = -1
