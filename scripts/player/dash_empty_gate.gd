class_name DashEmptyGate
extends RefCounted
## 칸이 비어 튕긴 신호의 간격·길이 시계 (순수, DashCharges가 하나 들고 update로 흘린다).
## 연달아 튕겨도 gap초에 한 번만 알리고, 알린 뒤 duration초 동안 pulse가 1 → 0으로 준다 (칸 점 흔들림이 읽는다).
## 내닫기 판정에는 닿지 않는다: 부르는 쪽이 알리고 싶을 때만 try_fire를 부른다.

var _cool := 0.0
var _left := 0.0
var _dur := 0.2
## 알린 횟수 (시험·진단용).
var fired: int = 0


func tick(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	_left = maxf(_left - delta, 0.0)


## 알려도 되면 true (간격 안이면 false). 알리면 간격·길이 시계를 새로 건다.
func try_fire(gap: float, duration: float) -> bool:
	if _cool > 0.0:
		return false
	_cool = gap
	_dur = maxf(duration, 0.01)
	_left = _dur
	fired += 1
	return true


## 신호가 도는 중이면 1 → 0, 아니면 0.
func pulse() -> float:
	return _left / _dur if _left > 0.0 else 0.0
