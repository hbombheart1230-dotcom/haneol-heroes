class_name PairLineQueue
extends RefCounted
## 짝 말을 차례로 내주는 줄 세우기 (순수 로직). 기존 한 줄 대사 뒤에 이어 띄운다.
## 마지막 줄(주인이 물러갈 때)은 주인이 떠난 뒤에야 나온다.

var _lines: PackedStringArray = PackedStringArray()
var _next := 0


func start(lines: PackedStringArray) -> void:
	_lines = lines
	_next = 0


func clear() -> void:
	_lines = PackedStringArray()
	_next = 0


func pending() -> int:
	return _lines.size() - _next


## 다음에 띄울 줄 ("" = 없음 또는 아직 아님). owner_present: 주인이 아직 싸우는 중.
func take(owner_present: bool) -> String:
	if _next >= _lines.size():
		return ""
	var last := _next == _lines.size() - 1 and _lines.size() >= 3
	if last and owner_present:
		return ""
	var s := _lines[_next]
	_next += 1
	return s
