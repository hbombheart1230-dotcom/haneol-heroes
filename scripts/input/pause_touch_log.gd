class_name PauseTouchLog
extends Node
## 판이 멈춘 동안(나무 일시정지) 온 손가락 누름·뗌을 적어 둔다 (TouchController의 자식, 멈춤 중에도 돈다).
## TouchController는 멈춤 동안 입력을 못 받아, 광폭 멈춤(FrenzyFreeze)이 풀릴 때 적힌 것을 차례로 넣는다
## (사용자 12-13 "모았는데 안터지는 경우": 풀리며 입력을 다 지워 쥔 모으기가 사라지고, 멈춘 동안 뗀 손도 놓쳤다).
## 광폭 멈춤이 켤 때(arm)만 적는다: 고르기·설정 화면 멈춤의 단추 누름은 전투 입력이 아니다 (그 화면은 닫힐 때 cancel_all).
## 이벤트를 먹지 않는다 (그림 화면·단추는 그대로 받는다). 끌기는 적지 않는다 (풀린 뒤 다음 끌기가 자리를 잡는다).

## 적힐 수 있는 최대 수 (멈춤이 길어져도 끝없이 쌓이지 않게, 넘으면 오래된 것부터 버림).
const MAX_EVENTS := 32

var _events: Array = []  # [InputEventScreenTouch, 시각(초)]
var _armed := false


func _init() -> void:
	name = "PauseTouchLog"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	note(event, Time.get_ticks_usec() / 1_000_000.0)


## 켜진 채 멈춘 동안의 누름·뗌만 적는다 (시험이 직접 부를 수 있다).
func note(event: InputEvent, time: float) -> void:
	if not _armed or not (event is InputEventScreenTouch) or not is_inside_tree() or not get_tree().paused:
		return
	if _events.size() >= MAX_EVENTS:
		_events.pop_front()  # 가득 차면 오래된 것을 버린다 (마지막 뗌은 남는다)
	_events.append([event.duplicate(), time])


## 멈추기 직전 (FrenzyFreeze._begin): 앞 기록을 비우고 적기 시작.
func arm() -> void:
	_events.clear()
	_armed = true


func armed() -> bool:
	return _armed


func size() -> int:
	return _events.size()


## 적힌 것을 넘기고 비운다 (적기도 끝).
func take() -> Array:
	var out := _events
	_events = []
	_armed = false
	return out


func clear() -> void:
	_events.clear()
	_armed = false
