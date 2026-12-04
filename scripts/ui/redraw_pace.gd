class_name RedrawPace
extends RefCounted
## 다시 그리기 간격 맞추기: 매 틀 새로 그리던 것(풀잎·불꽃·화면 글)을 초당 hz번만. 폰에서 GDScript _draw가 끊김의 몫이라
## (2026-12-03 S20: 한산할 때도 풀 1~3ms·HUD 1.2ms). 그리지 않은 틀에는 지난 그림이 그대로 남는다.
## 바로 보여야 하는 변화(key가 바뀜)와 빠르게 움직이는 연출(force)은 간격과 상관없이 곧바로.

var period: float
var _wait: float = 0.0
var _key: Variant = null


func _init(hz: float = 20.0) -> void:
	period = 1.0 / maxf(hz, 1.0)


## 이번 틀에 다시 그려야 하면 true. delta는 느려진 시간이어도 된다: 간격은 실제 시간으로 잰다 (멈칫·느린 장면에도 초당 hz번).
## 다음 간격 그리기를 sec초 미룬다 (층 여럿의 초당 hz번이 같은 틀에 겹치지 않게 처음에 한 번).
func delay(sec: float) -> void:
	_wait += sec


func due(delta: float, key: Variant = null, force: bool = false) -> bool:
	_wait -= delta / maxf(Engine.time_scale, 0.01)
	var changed: bool = typeof(key) != typeof(_key) or key != _key
	_key = key
	if not (force or changed or _wait <= 0.00001):
		return false
	_wait = period
	return true
